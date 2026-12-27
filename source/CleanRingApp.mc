import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.WatchUi;

class CleanRingApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [new CleanRingView(), new CleanRingDelegate()];
    }
}

// Zo heet de Home-app bij Garmin, zie home-app/resources/strings/strings.xml
const HOME_APP = "Clean Ring Home";

// De wijzerplaat vasthouden opent de Home-app, als die op het horloge staat
class CleanRingDelegate extends WatchUi.WatchFaceDelegate {

    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent) {
        var all = Complications.getComplications();
        for (var next = all.next(); next != null; next = all.next()) {
            if (HOME_APP.equals(next.longLabel)) {
                // Geen algemene catch hieromheen: die houdt op sommige horloges het openen tegen
                Complications.exitTo(next.complicationId);
                return true;
            }
        }
        return false;
    }
}
