import Toybox.Application;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

(:glance)
class HomeApp extends Application.AppBase {

    private var _view;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        // Meldt de app aan, zodat Clean Ring hem kan openen als je de wijzerplaat vasthoudt
        try {
            Complications.updateComplication(0, {:value => "Home"});
        } catch (e) {
        }
        _view = new HomeView();
        return [_view, new HomeDelegate(_view)];
    }

    function getGlanceView() {
        return [new HomeGlance()];
    }

    // Het adres of het token is op de telefoon veranderd
    function onSettingsChanged() {
        if (_view != null) {
            _view.start();
        }
    }
}

// De tegel in de lijst onder de wijzerplaat
(:glance)
class HomeGlance extends WatchUi.GlanceView {

    function initialize() {
        GlanceView.initialize();
    }

    function onUpdate(dc) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, dc.getHeight() / 2, Graphics.FONT_GLANCE, "Home", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
