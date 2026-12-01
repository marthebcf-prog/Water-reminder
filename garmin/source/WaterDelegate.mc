import Toybox.Lang;
import Toybox.WatchUi;

// Botones y pantalla táctil:
//   ARRIBA / deslizar abajo  → +      ABAJO / deslizar arriba → −
//   START (botón de arriba a la derecha) → Registrar
//   Tocar  - / + / Registrar en la pantalla
class WaterDelegate extends WatchUi.BehaviorDelegate {
    var modelo;
    var vista;

    function initialize(m, v) {
        BehaviorDelegate.initialize();
        modelo = m;
        vista = v;
    }

    function onTap(evento) {
        if (modelo.estado == null) {
            return false;
        }
        var xy = evento.getCoordinates();
        var zona = vista.zonaEn(xy[0], xy[1]);
        if (zona == :menos) {
            modelo.cambiar(-1);
        } else if (zona == :mas) {
            modelo.cambiar(1);
        } else if (zona == :registrar) {
            modelo.registrar();
        }
        return true;
    }

    function onSelect() {
        modelo.registrar();
        return true;
    }

    function onPreviousPage() {
        modelo.cambiar(1);
        return true;
    }

    function onNextPage() {
        modelo.cambiar(-1);
        return true;
    }
}
