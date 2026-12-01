import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// App del reloj: muestra a tu mascota y tu progreso, y registra agua con + / −.
class WaterApp extends Application.AppBase {
    var modelo;

    function initialize() {
        AppBase.initialize();
        modelo = new Modelo();
    }

    function onStart(state) {
        modelo.iniciar();
    }

    function onStop(state) {
        modelo.detener();
    }

    function getInitialView() {
        var vista = new WaterView(modelo);
        return [vista, new WaterDelegate(modelo, vista)];
    }
}
