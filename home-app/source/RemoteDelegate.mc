import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Knoppen en aanraken in de afstandsbediening
class RemoteDelegate extends WatchUi.BehaviorDelegate {

    private var _view;

    // Heeft dit horloge ooit gemeld dat de knop BACK werd ingedrukt, en wanneer was dat voor het laatst?
    private var _tellsBack = Application.Storage.getValue("back") == true;
    private var _backKey = null;

    // Hoe vaak achter elkaar kwam er een "terug" waar geen knop en geen slepen bij hoorde?
    private var _strays = 0;
    private var _strayAt = null;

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
        if (event.getKey() == WatchUi.KEY_ESC) {
            _backKey = System.getTimer();
            if (!_tellsBack) {
                _tellsBack = true;
                Application.Storage.setValue("back", true);
            }
        }
        return false;
    }

    // BACK sluit de afstandsbediening. Een swipe naar rechts geldt op Garmin ook als "terug", maar die is
    // hier voor de tv. Het verschil: alleen bij de knop meldt het horloge eerst dat hij is ingedrukt
    function onBack() {
        var now = System.getTimer();
        if ((_backKey != null && now - _backKey < 3000) || isStuck(now)) {
            _view.close();
        } else {
            _view.swipe(WatchUi.SWIPE_RIGHT);
        }
        return true;
    }

    // Je moet er altijd uit kunnen. Op een horloge dat het indrukken van BACK nog nooit heeft gemeld,
    // sluit daarom ook vier keer terug vlak na elkaar
    private function isStuck(now) {
        if (_tellsBack || _view.wasDragged()) {
            _strays = 0;
            return false;
        }
        _strays = _strayAt != null && now - _strayAt < 1000 ? _strays + 1 : 1;
        _strayAt = now;
        return _strays > 3;
    }
}
