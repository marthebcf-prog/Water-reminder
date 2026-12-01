// API para la app del reloj Garmin.
//
// Desde el reloj (sin login; el reloj guarda un "token" largo y secreto):
//   POST { accion: "solicitar", token }            → { vinculado:false, codigo } o el estado si ya está vinculado
//   POST { accion: "estado", token }               → estado del día
//   POST { accion: "registrar", token, cantidad }  → registra agua y devuelve el estado
//
// Desde la app web (con Authorization: Bearer <token de Firebase>):
//   POST { accion: "vincular", codigo }            → liga el reloj que muestra ese código a tu cuenta
//   POST { accion: "estadoWeb" }                   → cuántos relojes tienes vinculados
//   POST { accion: "desvincular" }                 → quita todos tus relojes
const { getAdmin, usuarioDesdeRequest } = require("./_lib");

const ZONA = "America/Mexico_City";
const CODIGO_VIGENCIA_MS = 15 * 60 * 1000;

function fechaMx(ts) {
  const p = Object.fromEntries(
    new Intl.DateTimeFormat("en-CA", { timeZone: ZONA, year: "numeric", month: "2-digit", day: "2-digit" })
      .formatToParts(new Date(ts)).map((x) => [x.type, x.value])
  );
  return `${p.year}-${p.month}-${p.day}`;
}

// Mismo formato que usa la app: "06:05 p.m."
function horaMx(ts) {
  const p = Object.fromEntries(
    new Intl.DateTimeFormat("en-US", { timeZone: ZONA, hour: "2-digit", minute: "2-digit", hour12: true })
      .formatToParts(new Date(ts)).map((x) => [x.type, x.value])
  );
  const ampm = String(p.dayPeriod || "").toUpperCase().startsWith("P") ? "p.m." : "a.m.";
  return `${p.hour}:${p.minute} ${ampm}`;
}

function diaAnterior(fecha) {
  const d = new Date(fecha + "T12:00:00Z");
  d.setUTCDate(d.getUTCDate() - 1);
  return d.toISOString().slice(0, 10);
}

// Igual que calcularRacha() de la app
function calcularRacha(historial, hoy) {
  const ordenado = [...(historial || [])].sort((a, b) => String(b.fecha).localeCompare(String(a.fecha)));
  let cuenta = 0;
  let esperada = hoy;
  for (const d of ordenado) {
    if (d.fecha === hoy && d.total < d.metaDelDia) { esperada = diaAnterior(hoy); continue; }
    if (d.fecha !== esperada) break;
    if (d.total >= d.metaDelDia && d.metaDelDia > 0) { cuenta++; esperada = diaAnterior(d.fecha); }
    else break;
  }
  return cuenta;
}

function nivelPorRacha(r) {
  return r === 0 ? "sin_skin" : r <= 7 ? "cobre" : r <= 20 ? "plata" : r <= 50 ? "dorado" : "diamante";
}

function estadoDesdeUsuario(u, ahora) {
  const perfil = u.perfil || {};
  const hoy = fechaMx(ahora);
  const unidad = perfil.unidad === "oz" ? "oz" : "ml";
  const meta = Number(unidad === "oz" ? perfil.metaOz : perfil.metaMl) || 0;
  const dia = u.diaActual || {};
  const llevas = dia.fecha === hoy ? Math.round(Number(dia.ml) || 0) : 0;
  const racha = calcularRacha(u.historial, hoy);
  return {
    vinculado: true,
    nombre: perfil.nombre || "",
    unidad,
    meta,
    llevas,
    porcentaje: meta > 0 ? Math.min(100, Math.round((llevas / meta) * 100)) : 0,
    mascota: perfil.mascotaTipo || "gota",
    nivel: nivelPorRacha(racha),
    racha,
    tamanoVaso: Number(perfil.tamanoVasoDefault) || (unidad === "oz" ? 8 : 250),
  };
}

function codigoNuevo() {
  return String(Math.floor(100000 + Math.random() * 900000));
}

function tokenValido(t) {
  return typeof t === "string" && /^[A-Za-z0-9]{16,64}$/.test(t);
}

module.exports = async (req, res) => {
  try {
    if (req.method !== "POST") return res.status(405).json({ error: "Método no permitido" });
    const body = typeof req.body === "string" ? JSON.parse(req.body || "{}") : req.body || {};
    const accion = body.accion;
    const db = getAdmin().firestore();
    const ahora = Date.now();

    // ── Acciones desde la app web (requieren sesión) ──
    if (accion === "vincular" || accion === "estadoWeb" || accion === "desvincular") {
      const uid = await usuarioDesdeRequest(req);
      if (!uid) return res.status(401).json({ error: "No autorizado" });

      if (accion === "estadoWeb") {
        const q = await db.collection("relojes").where("uid", "==", uid).get();
        return res.status(200).json({ ok: true, relojes: q.size });
      }
      if (accion === "desvincular") {
        const q = await db.collection("relojes").where("uid", "==", uid).get();
        await Promise.all(q.docs.map((d) => d.ref.delete()));
        return res.status(200).json({ ok: true, relojes: 0 });
      }
      const codigo = String(body.codigo || "").replace(/\D/g, "");
      if (codigo.length !== 6) return res.status(400).json({ error: "El código tiene 6 números" });
      const q = await db.collection("relojes").where("codigo", "==", codigo).get();
      const pendiente = q.docs.find((d) => !d.data().uid && Number(d.data().expira) > ahora);
      if (!pendiente) return res.status(404).json({ error: "Código no encontrado o vencido. Abre la app en el reloj para ver uno nuevo." });
      await pendiente.ref.set({ uid, codigo: null, vinculadoEn: ahora }, { merge: true });
      const q2 = await db.collection("relojes").where("uid", "==", uid).get();
      return res.status(200).json({ ok: true, relojes: q2.size });
    }

    // ── Acciones desde el reloj ──
    if (!tokenValido(body.token)) return res.status(400).json({ error: "Token inválido" });
    const relojRef = db.collection("relojes").doc(body.token);
    const relojSnap = await relojRef.get();
    const reloj = relojSnap.exists ? relojSnap.data() : {};

    if (!reloj.uid) {
      // Aún no vinculado: dar (o renovar) un código para escribir en la app web
      let codigo = reloj.codigo;
      if (!codigo || !(Number(reloj.expira) > ahora)) {
        codigo = codigoNuevo();
        await relojRef.set({ codigo, expira: ahora + CODIGO_VIGENCIA_MS, creado: reloj.creado || ahora }, { merge: true });
      }
      return res.status(200).json({ vinculado: false, codigo });
    }

    const userRef = db.collection("usuarios").doc(reloj.uid);

    if (accion === "registrar") {
      const cantidad = Math.round(Number(body.cantidad));
      if (!(cantidad > 0 && cantidad <= 3000)) return res.status(400).json({ error: "Cantidad inválida" });
      const estado = await db.runTransaction(async (tx) => {
        const snap = await tx.get(userRef);
        const u = snap.exists ? snap.data() : {};
        const hoy = fechaMx(ahora);
        const perfil = u.perfil || {};
        const meta = Number(perfil.unidad === "oz" ? perfil.metaOz : perfil.metaMl) || 0;
        const previo = u.diaActual && u.diaActual.fecha === hoy
          ? u.diaActual
          : { fecha: hoy, ml: 0, registros: [], ejercicios: [] };
        const registro = { id: `reloj-${ahora}`, hora: horaMx(ahora), bebidaId: "agua", cantidad, fecha: hoy, cuentaParaMeta: true, origen: "reloj" };
        const diaActual = {
          ...previo,
          ml: (Number(previo.ml) || 0) + cantidad,
          registros: [registro, ...(previo.registros || [])],
          ejercicios: previo.ejercicios || [],
        };
        const historial = [
          ...(u.historial || []).filter((d) => d.fecha !== hoy),
          { fecha: hoy, total: diaActual.ml, metaDelDia: meta },
        ];
        const intervalo = Number(perfil.intervaloMs) || 90 * 60 * 1000;
        const cambios = { diaActual, historial, proximoAviso: ahora + intervalo };
        tx.set(userRef, cambios, { merge: true });
        return estadoDesdeUsuario({ ...u, ...cambios }, ahora);
      });
      return res.status(200).json({ ...estado, registrado: cantidad });
    }

    // "solicitar" o "estado" ya vinculado
    const userSnap = await userRef.get();
    return res.status(200).json(estadoDesdeUsuario(userSnap.exists ? userSnap.data() : {}, ahora));
  } catch (e) {
    console.error(e);
    return res.status((e && e.status) || 500).json({ error: String((e && e.message) || e) });
  }
};

module.exports._internos = { horaMx, fechaMx, calcularRacha, estadoDesdeUsuario };
