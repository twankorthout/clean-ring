import Toybox.Lang;
import Toybox.WatchUi;

// Knoppen en aanraken
class HomeDelegate extends WatchUi.BehaviorDelegate {

    private var _view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onKey(event) {
        var key = event.getKey();
        if (key == WatchUi.KEY_ENTER) {
            _view.run();
        } else if (key == WatchUi.KEY_UP) {
            _view.turn(-1);
        } else if (key == WatchUi.KEY_DOWN) {
            _view.turn(1);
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

    function onSwipe(event) {
        var way = event.getDirection();
        if (way == WatchUi.SWIPE_UP || way == WatchUi.SWIPE_DOWN) {
            _view.swipe(way == WatchUi.SWIPE_UP);
            return true;
        }
        return false;
    }

    function onBack() {
        return _view.back();
    }
}
