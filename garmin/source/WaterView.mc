import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Pantalla redonda (diseñada para 390x390, se escala a otros tamaños).
class WaterView extends WatchUi.View {
    const AZUL = 0x1187C9;
    const AZUL_CLARO = 0x7EC8F0;
    const GRIS = 0x333A40;
    const VERDE = 0x34D399;

    var modelo;
    var nombreBitmap = null;
    var bitmap = null;

    // Zonas para tocar (se calculan al dibujar)
    var zonaMenos = [0, 0, 0];      // x, y, radio
    var zonaMas = [0, 0, 0];
    var zonaBoton = [0, 0, 0, 0];   // x, y, ancho, alto

    function initialize(m) {
        View.initialize();
        modelo = m;
    }

    function recurso(nombre) {
        var mapa = {
            "gota_zzz" => Rez.Drawables.gota_zzz,
            "gota_normal" => Rez.Drawables.gota_normal,
            "gota_feliz" => Rez.Drawables.gota_feliz,
            "gatito_zzz" => Rez.Drawables.gatito_zzz,
            "gatito_normal" => Rez.Drawables.gatito_normal,
            "gatito_feliz" => Rez.Drawables.gatito_feliz,
            "perro_sin_skin_zzz" => Rez.Drawables.perro_sin_skin_zzz,
            "perro_sin_skin_normal" => Rez.Drawables.perro_sin_skin_normal,
            "perro_sin_skin_feliz" => Rez.Drawables.perro_sin_skin_feliz,
            "perro_cobre_zzz" => Rez.Drawables.perro_cobre_zzz,
            "perro_cobre_normal" => Rez.Drawables.perro_cobre_normal,
            "perro_cobre_feliz" => Rez.Drawables.perro_cobre_feliz,
            "perro_plata_zzz" => Rez.Drawables.perro_plata_zzz,
            "perro_plata_normal" => Rez.Drawables.perro_plata_normal,
            "perro_plata_feliz" => Rez.Drawables.perro_plata_feliz,
            "perro_dorado_zzz" => Rez.Drawables.perro_dorado_zzz,
            "perro_dorado_normal" => Rez.Drawables.perro_dorado_normal,
            "perro_dorado_feliz" => Rez.Drawables.perro_dorado_feliz,
            "perro_diamante_zzz" => Rez.Drawables.perro_diamante_zzz,
            "perro_diamante_normal" => Rez.Drawables.perro_diamante_normal,
            "perro_diamante_feliz" => Rez.Drawables.perro_diamante_feliz
        };
        var id = mapa[nombre];
        if (id == null) {
            id = Rez.Drawables.gota_normal;
        }
        return id;
    }

    // Carga la imagen solo cuando cambia (ahorra memoria y batería)
    function dibujarMascota(dc, nombre, cx, y) {
        if (nombre != nombreBitmap) {
            bitmap = WatchUi.loadResource(recurso(nombre));
            nombreBitmap = nombre;
        }
        dc.drawBitmap(cx - bitmap.getWidth() / 2, y, bitmap);
    }

    function nombreMascota() {
        var e = modelo.estado;
        var expresion = "normal";
        if (modelo.festejando() || e["porcentaje"] >= 100) {
            expresion = "feliz";
        } else if (e["llevas"] == 0) {
            expresion = "zzz";
        }
        var tipo = e["mascota"];
        if (tipo == "perrito") {
            return "perro_" + e["nivel"] + "_" + expresion;
        }
        if (tipo == "gatito") {
            return "gatito_" + expresion;
        }
        return "gota_" + expresion;
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var s = w / 390.0;
        var cx = w / 2;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        if (modelo.codigo != null) {
            dibujarVinculacion(dc, cx, s);
        } else if (modelo.estado == null) {
            dibujarMascota(dc, "gota_normal", cx, (70 * s).toNumber());
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, (260 * s).toNumber(), Graphics.FONT_SMALL, modelo.mensaje, Graphics.TEXT_JUSTIFY_CENTER);
        } else {
            dibujarPrincipal(dc, w, h, cx, s);
        }
    }

    function dibujarVinculacion(dc, cx, s) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (60 * s).toNumber(), Graphics.FONT_SMALL, "Vincula tu reloj", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0xA0AEC0, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (110 * s).toNumber(), Graphics.FONT_XTINY,
            "En la app web toca\n\"Vincular mi reloj Garmin\"\ny escribe este codigo:", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(AZUL_CLARO, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (215 * s).toNumber(), Graphics.FONT_NUMBER_MEDIUM, modelo.codigo, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0x718096, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (320 * s).toNumber(), Graphics.FONT_XTINY, "Cambia cada 15 min", Graphics.TEXT_JUSTIFY_CENTER);
    }

    function dibujarPrincipal(dc, w, h, cx, s) {
        var e = modelo.estado;
        var cy = h / 2;
        var pct = e["porcentaje"];

        // Anillo de progreso alrededor de la pantalla
        var r = cx - (8 * s).toNumber();
        dc.setPenWidth((10 * s).toNumber());
        dc.setColor(GRIS, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, r);
        if (pct >= 100) {
            dc.setColor(VERDE, Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(cx, cy, r);
        } else if (pct > 0) {
            dc.setColor(AZUL, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 90, 90 - (360 * pct / 100));
        }
        dc.setPenWidth(1);

        // Mascota
        dibujarMascota(dc, nombreMascota(), cx, (32 * s).toNumber());

        // Progreso
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var texto = e["llevas"] + " / " + e["meta"] + " " + e["unidad"];
        dc.drawText(cx, (188 * s).toNumber(), Graphics.FONT_SMALL, texto, Graphics.TEXT_JUSTIFY_CENTER);

        // Selector  −  cantidad  +
        var yFila = (262 * s).toNumber();
        var rad = (27 * s).toNumber();
        var dx = (105 * s).toNumber();
        zonaMenos = [cx - dx, yFila, rad + (12 * s).toNumber()];
        zonaMas = [cx + dx, yFila, rad + (12 * s).toNumber()];
        dc.setColor(GRIS, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx - dx, yFila, rad);
        dc.fillCircle(cx + dx, yFila, rad);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - dx, yFila, Graphics.FONT_MEDIUM, "-", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(cx + dx, yFila, Graphics.FONT_MEDIUM, "+", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(AZUL_CLARO, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, yFila, Graphics.FONT_MEDIUM, modelo.cantidad + " " + e["unidad"], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Botón Registrar
        var bw = (180 * s).toNumber();
        var bh = (46 * s).toNumber();
        var bx = cx - bw / 2;
        var by = (305 * s).toNumber();
        zonaBoton = [bx, by, bw, bh];
        dc.setColor(modelo.enviando ? GRIS : AZUL, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(bx, by, bw, bh, bh / 2);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, by + bh / 2, Graphics.FONT_SMALL, modelo.enviando ? "Enviando..." : "Registrar",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Mensaje (¡+250 ml!, sin conexión, etc.)
        if (modelo.mensaje != null && !modelo.mensaje.equals("") && !modelo.enviando) {
            dc.setColor(modelo.festejando() ? VERDE : 0xF6AD55, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, (356 * s).toNumber(), Graphics.FONT_XTINY, modelo.mensaje, Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    // ¿En qué parte de la pantalla tocaste?
    function zonaEn(x, y) {
        if (dentroCirculo(zonaMenos, x, y)) {
            return :menos;
        }
        if (dentroCirculo(zonaMas, x, y)) {
            return :mas;
        }
        if (x >= zonaBoton[0] && x <= zonaBoton[0] + zonaBoton[2] && y >= zonaBoton[1] - 10 && y <= zonaBoton[1] + zonaBoton[3] + 10) {
            return :registrar;
        }
        return null;
    }

    function dentroCirculo(z, x, y) {
        var dx = x - z[0];
        var dy = y - z[1];
        return dx * dx + dy * dy <= z[2] * z[2];
    }
}
