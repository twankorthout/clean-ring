import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Knoppen en aanraken in de afstandsbediening
class RemoteDelegate extends WatchUi.BehaviorDelegate {

    private var _view;
    private var _keysWork = false;
    private var _backKey = null;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onKey(event) {
        var key = event.getKey();
        if (key == WatchUi.KEY_ENTER) {
            _view.home();
        } else if (key == WatchUi.KEY_UP) {
            _view.turnVolume(1);
        } else if (key == WatchUi.KEY_DOWN) {
            _view.turnVolume(-1);
        } else {
            return false;
        }
        return true;
    }

    function onTap(event) {
        var at = event.getCoordinates();
        _view.tap(at[0], at[1]);
        return true;
    }

    // Iets langer op een knop drukken is ook gewoon drukken
    function onHold(event) {
        return onTap(event);
    }

    function onDrag(event) {
        var at = event.getCoordinates();
        _view.drag(event.getType(), at[0], at[1]);
        return true;
    }

    function onSwipe(event) {
        _view.swipe(event.getDirection());
        return true;
    }

    // Alleen onthouden: hieraan is de knop BACK te herkennen
    function onKeyPressed(event) {
        _keysWork = true;
        if (event.getKey() == WatchUi.KEY_ESC) {
            _backKey = System.getTimer();
        }
        return false;
    }

    // BACK sluit de afstandsbediening. Een swipe naar rechts geldt op Garmin ook als "terug",
    // maar die is hier voor de tv
    function onBack() {
        var key = _backKey != null && System.getTimer() - _backKey < 3000;
        if (!key && _view.wasDragged()) {
            return true;
        }
        if (!key && _keysWork) {
            _view.swipe(WatchUi.SWIPE_RIGHT);
            return true;
        }
        _backKey = null;
        _view.close();
        return true;
    }
}
