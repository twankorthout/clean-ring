import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;

// De stand in huis, zoals sensor.horloge die geeft: stukjes met een streep ertussen,
// bijvoorbeeld "on|on 12|18.5|18.5|17|15|19|1". Het tweede stukje is de tv, met het volume erachter.
enum { F_LIGHTS, F_TV, F_INSIDE, F_HEATING, F_SLEEP, F_AWAY, F_HOME, F_DARK, PIECES }

class House {

    // Net opgehaald, of nog van de vorige keer?
    var fresh = false;

    private var _facts;

    function initialize() {
        _facts = split(Application.Storage.getValue("facts"));
    }

    // Neemt een antwoord van Home Assistant over, als er een stand in zit
    function read(data) {
        var state = data instanceof Lang.Dictionary ? data["state"] : null;
        var facts = split(state);
        if (facts == null) {
            return;
        }
        _facts = facts;
        fresh = true;
        Application.Storage.setValue("facts", state);
    }

    function isKnown() {
        return _facts != null;
    }

    function isLit() {
        return fresh && _facts[F_LIGHTS].equals("on");
    }

    function isDark() {
        return _facts != null && _facts[F_DARK].equals("1");
    }

    // Een temperatuur, of null
    function degrees(what) {
        return _facts == null ? null : _facts[what].toFloat();
    }

    // "on", "off" of iets als "unavailable"
    function tv() {
        if (_facts == null) {
            return "";
        }
        var gap = _facts[F_TV].find(" ");
        return gap == null ? _facts[F_TV] : _facts[F_TV].substring(0, gap);
    }

    function isTvOn() {
        return fresh && tv().equals("on");
    }

    // Alleen uit als Home Assistant dat net gezegd heeft; bij twijfel doen alle knoppen het
    function isTvOff() {
        return fresh && !tv().equals("on");
    }

    // Het volume van 0 tot en met 100, of null
    function volume() {
        var gap = _facts == null ? null : _facts[F_TV].find(" ");
        return gap == null ? null : _facts[F_TV].substring(gap + 1, _facts[F_TV].length()).toNumber();
    }

    // Wat het horloge zelf net gedaan heeft, tot Home Assistant de echte stand geeft
    function setTv(on) {
        if (_facts != null && !tv().equals(on ? "on" : "off")) {
            _facts[F_TV] = on ? "on" : "off";
        }
    }

    function turnVolume(by) {
        var now = volume();
        if (now != null) {
            now += by;
            _facts[F_TV] = tv() + " " + (now < 0 ? 0 : (now > 100 ? 100 : now));
        }
    }

    private function split(text) {
        if (!(text instanceof Lang.String)) {
            return null;
        }
        var parts = [];
        var bar = text.find("|");
        while (bar != null) {
            parts.add(text.substring(0, bar));
            text = text.substring(bar + 1, text.length());
            bar = text.find("|");
        }
        parts.add(text);
        return parts.size() == PIECES ? parts : null;
    }
}
