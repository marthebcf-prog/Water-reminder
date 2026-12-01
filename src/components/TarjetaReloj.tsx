import { useEffect, useState } from "react";
import { auth } from "../lib/firebase";

async function llamarReloj(body: any) {
  const user = auth.currentUser;
  if (!user) throw new Error("Inicia sesión primero");
  const token = await user.getIdToken();
  const r = await fetch("/api/reloj", {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` },
    body: JSON.stringify(body),
  });
  const data = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(data.error || `Error ${r.status}`);
  return data;
}

const caja = {
  width: "100%", maxWidth: "380px", borderRadius: "16px", padding: "12px 16px", marginBottom: "14px",
  background: "white", border: "1.5px solid #E0EAF2",
} as const;
const boton = {
  border: "none", borderRadius: "12px", padding: "8px 12px", fontSize: "12px", fontWeight: "700",
  cursor: "pointer", whiteSpace: "nowrap",
} as const;

export function TarjetaReloj() {
  const [relojes, setRelojes] = useState<number | null>(null);
  const [abierta, setAbierta] = useState(false);
  const [codigo, setCodigo] = useState("");
  const [ocupado, setOcupado] = useState(false);
  const [mensaje, setMensaje] = useState<string | null>(null);

  useEffect(() => {
    llamarReloj({ accion: "estadoWeb" }).then((d) => setRelojes(d.relojes || 0)).catch(() => setRelojes(0));
  }, []);

  const ejecutar = async (fn: () => Promise<void>) => {
    setOcupado(true); setMensaje(null);
    try { await fn(); } catch (e: any) { setMensaje(e?.message || "Algo falló, intenta de nuevo"); }
    setOcupado(false);
  };

  if (relojes === null) return null;

  if (relojes > 0 && !abierta) {
    return (
      <div style={{ ...caja, display: "flex", alignItems: "center", justifyContent: "space-between", gap: "10px" }}>
        <div style={{ fontSize: "13px", fontWeight: "700", color: "#1187c9" }}>⌚ Reloj Garmin vinculado</div>
        <button style={{ ...boton, background: "white", color: "#94A3B8", border: "1.5px solid #E0EAF2" }}
          onClick={() => setAbierta(true)}>Opciones</button>
      </div>
    );
  }

  if (!abierta) {
    return (
      <button onClick={() => setAbierta(true)}
        style={{ ...caja, cursor: "pointer", textAlign: "left", fontSize: "13px", fontWeight: "700", color: "#1187c9" }}>
        ⌚ Vincular mi reloj Garmin
      </button>
    );
  }

  return (
    <div style={caja}>
      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
        <div style={{ fontSize: "13px", fontWeight: "700", color: "#1187c9" }}>⌚ Reloj Garmin</div>
        <button style={{ ...boton, background: "transparent", color: "#94A3B8", padding: "4px" }}
          onClick={() => { setAbierta(false); setMensaje(null); }}>✕</button>
      </div>
      <div style={{ fontSize: "11px", color: "#678098", margin: "6px 0 10px" }}>
        Abre la app <b>Water</b> en tu reloj: te mostrará un código de 6 números. Escríbelo aquí.
      </div>
      <div style={{ display: "flex", gap: "8px" }}>
        <input value={codigo} inputMode="numeric" maxLength={6} placeholder="123456"
          onChange={(e) => setCodigo(e.target.value.replace(/\D/g, "").slice(0, 6))}
          style={{ flex: 1, padding: "8px 12px", borderRadius: "12px", border: "1.5px solid #d0e8f5", fontSize: "18px", letterSpacing: "4px", textAlign: "center", color: "#1187c9", fontWeight: "bold", outline: "none" }} />
        <button disabled={ocupado || codigo.length !== 6} style={{ ...boton, background: codigo.length === 6 ? "#1187c9" : "#CBD5E1", color: "white" }}
          onClick={() => ejecutar(async () => {
            const d = await llamarReloj({ accion: "vincular", codigo });
            setRelojes(d.relojes || 1); setCodigo("");
            setMensaje("¡Listo! Tu reloj ya está vinculado ⌚💧");
          })}>
          {ocupado ? "..." : "Vincular"}
        </button>
      </div>
      {mensaje && <div style={{ fontSize: "12px", color: "#047857", marginTop: "8px" }}>{mensaje}</div>}
      {relojes > 0 && (
        <button disabled={ocupado} style={{ ...boton, background: "white", color: "#B45309", border: "1.5px solid #FCD34D", marginTop: "10px" }}
          onClick={() => ejecutar(async () => {
            const d = await llamarReloj({ accion: "desvincular" });
            setRelojes(d.relojes || 0);
            setMensaje("Reloj desvinculado");
          })}>
          Desvincular reloj
        </button>
      )}
    </div>
  );
}
