import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Knoppen en aanraken in de afstandsbediening
class RemoteDelegate extends WatchUi.BehaviorDelegate {

    private var _view;

    // Heeft dit horloge ooit gemeld dat de knop BACK werd ingedrukt? En wanneer was dat voor het laatst,
    // en wanneer kwam er een "terug" waar geen knop bij hoorde?
    private var _tellsBack = Application.Storage.getValue("back") == true;
    private var _backKey = null;
    private var _backSwipe = null;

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
    // hier voor de tv. Alleen bij de knop meldt het horloge eerst dat hij is ingedrukt. Heeft het dat nog
    // nooit gedaan, dan sluit twee keer terug kort na elkaar ook: je moet er altijd uit kunnen
    function onBack() {
        var now = System.getTimer();
        var key = _backKey != null && now - _backKey < 3000;
        var twice = !_tellsBack && _backSwipe != null && now - _backSwipe < 2000;
        if (key || (twice && !_view.wasDragged())) {
            _view.close();
        } else {
            _backSwipe = now;
            _view.swipe(WatchUi.SWIPE_RIGHT);
        }
        return true;
    }
}
