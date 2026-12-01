import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// Habla con el servidor (a través del iPhone) y guarda el estado del día.
class Modelo {
    const URL = "https://water-reminder-psi.vercel.app/api/reloj";

    var token;            // secreto de este reloj (se genera una vez)
    var codigo = null;    // código de 6 números mientras no está vinculado
    var estado = null;    // respuesta del servidor cuando ya está vinculado
    var cantidad = 250;   // cantidad elegida con + / −
    var cantidadElegida = false;
    var mensaje = "Conectando...";
    var enviando = false;
    var festejoHasta = 0;
    var timer = null;
    var ticks = 0;

    function initialize() {
        token = Application.Storage.getValue("token");
        if (token == null) {
            token = generarToken();
            Application.Storage.setValue("token", token);
        }
        var c = Application.Storage.getValue("cantidad");
        if (c != null) {
            cantidad = c;
            cantidadElegida = true;
        }
    }

    function generarToken() {
        Math.srand(System.getTimer() + Time.now().value());
        var letras = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789";
        var t = "";
        for (var i = 0; i < 32; i++) {
            var n = Math.rand() % letras.length();
            t += letras.substring(n, n + 1);
        }
        return t;
    }

    function iniciar() {
        pedir("solicitar", null);
        timer = new Timer.Timer();
        timer.start(method(:alTick), 5000, true);
    }

    function detener() {
        if (timer != null) {
            timer.stop();
        }
    }

    // Cada 5 s: si espera vinculación, pregunta; si ya está vinculado, refresca cada minuto.
    function alTick() as Void {
        ticks += 1;
        if (enviando) {
            return;
        }
        if (estado == null || ticks % 12 == 0) {
            pedir("estado", null);
        }
        WatchUi.requestUpdate();
    }

    function pedir(accion, cantidadEnviar) {
        var params = { "accion" => accion, "token" => token };
        if (cantidadEnviar != null) {
            params["cantidad"] = cantidadEnviar;
        }
        var opciones = {
            :method => Communications.HTTP_REQUEST_METHOD_POST,
            :headers => { "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON },
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        };
        Communications.makeWebRequest(URL, params, opciones, method(:alResponder));
    }

    function alResponder(codigoHttp, datos) as Void {
        enviando = false;
        if (codigoHttp == 200 && datos instanceof Dictionary) {
            if (datos["vinculado"] == true) {
                estado = datos;
                codigo = null;
                mensaje = "";
                if (!cantidadElegida && datos["tamanoVaso"] != null) {
                    cantidad = datos["tamanoVaso"];
                }
                if (datos["registrado"] != null) {
                    mensaje = "+" + datos["registrado"] + " " + datos["unidad"] + " ¡Bien!";
                    festejoHasta = System.getTimer() + 4000;
                }
            } else {
                estado = null;
                codigo = datos["codigo"];
                mensaje = "";
            }
        } else if (codigoHttp == Communications.BLE_CONNECTION_UNAVAILABLE) {
            mensaje = "Sin conexion con el iPhone";
        } else {
            mensaje = "Error " + codigoHttp;
        }
        WatchUi.requestUpdate();
    }

    function esOz() {
        return estado != null && estado["unidad"] == "oz";
    }

    function cambiar(direccion) {
        var paso = esOz() ? 1 : 50;
        var maximo = esOz() ? 40 : 1500;
        cantidad += paso * direccion;
        if (cantidad < paso) {
            cantidad = paso;
        }
        if (cantidad > maximo) {
            cantidad = maximo;
        }
        cantidadElegida = true;
        Application.Storage.setValue("cantidad", cantidad);
        WatchUi.requestUpdate();
    }

    function registrar() {
        if (estado == null) {
            pedir("estado", null);
            return;
        }
        if (enviando) {
            return;
        }
        enviando = true;
        mensaje = "Enviando...";
        pedir("registrar", cantidad);
        WatchUi.requestUpdate();
    }

    function festejando() {
        return System.getTimer() < festejoHasta;
    }
}
