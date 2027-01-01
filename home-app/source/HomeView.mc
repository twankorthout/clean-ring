import Toybox.Application;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// De zes knoppen, met de klok mee vanaf boven: 12, 16, 20, 0, 4 en 8 uur
const TV = 0;
const ARRIVE = 1;
const LIGHTS = 2;
const SLEEP = 3;
const HEATING = 4;
const LEAVE = 5;

// Tekst op het horloge, de naam die Home Assistant krijgt en de plaats op het scherm.
// De tv heeft een eigen scherm
const NAMES = ["TV", "I’m home", "Lights", "Sleep", "Heating", "Leaving"];
const CODES = [null, "home", "lights", "sleep", "heating", "leaving"];
const SPOT_X = [208, 328, 328, 208, 88, 88];
const SPOT_Y = [70, 139, 277, 346, 277, 139];

// Iconen in de lettertypen icons en marks; A tot en met F horen bij de knoppen
const ICONS = ["A", "B", "C", "D", "E", "F"];
const ICON_LOWER = "G";
const ICON_HIGHER = "H";

// Verwarming: van 15 tot 22 graden, per halve graad
const COLDEST = 15.0;
const WARMEST = 22.0;

// Tijden in milliseconden
const IDLE = 30000;
const PATIENCE = 20000;
const GOODBYE = 1700;

class HomeView extends Page {

    enum { MENU, DIAL, SENDING, DONE, PROBLEM }

    private var _ring;
    private var _link = new HomeLink();
    private var _house = new House();
    private var _smallFont;
    private var _tempFont;
    private var _tick = new Timer.Timer();
    private var _pause = new Timer.Timer();

    private var _screen = MENU;
    private var _selected = 0;
    private var _target = 19.0;
    private var _adjusted = false;
    private var _word = "";
    private var _began = 0;
    private var _opened = null;
    private var _remote = null;
    private var _reopened = null;

    function initialize() {
        Page.initialize();
        _ring = new Ring();
        _link.answer = method(:onAnswer);
        // De knoppen staan vier uur uit elkaar, dus het uur wijst de knop aan die je nu waarschijnlijk wilt
        var clock = System.getClockTime();
        _selected = Math.round((clock.hour + clock.min / 60.0 + 12) / 4).toNumber() % 6;
    }

    function onLayout(dc) {
        Page.onLayout(dc);
        _smallFont = WatchUi.loadResource(Rez.Fonts.SmallFont);
        _tempFont = WatchUi.loadResource(Rez.Fonts.TempFont);
    }

    function onShow() {
        // Een melding over de app heen mag niets opnieuw laten beginnen
        if (_opened == null) {
            _opened = System.getTimer();
            start();
        } else if (_remote != null) {
            returned();
        }
    }

    // Laat de knoppen zien en vraagt intussen de stand in huis
    function start() {
        // Met de afstandsbediening open valt hier niets te doen
        if (_remote != null) {
            return;
        }
        _tick.stop();
        _house.fresh = false;
        _screen = MENU;
        if (!_link.isSet()) {
            _screen = PROBLEM;
            report(ICONS[ARRIVE], QUIET, "Set up", "Add address and token", "in the Connect IQ app");
        } else if (!System.getDeviceSettings().phoneConnected) {
            _screen = PROBLEM;
            report(MARK_NO_PHONE, BAD, "No phone", "Tap to retry", "");
        } else {
            _link.look();
        }
        awake();
        WatchUi.requestUpdate();
    }

    // --- Bediening ---

    // START, of een tik in het midden
    function run() {
        awake();
        if (_screen == MENU && _selected == TV) {
            openRemote();
            return;
        } else if (_screen == MENU && _selected == HEATING) {
            openDial();
        } else if (_screen == MENU || _screen == DIAL) {
            submit();
        } else if (_screen == PROBLEM) {
            start();
        } else if (_screen == DONE) {
            leave();
        }
        WatchUi.requestUpdate();
    }

    // UP is -1 en DOWN is 1: een knop verder over de ring, of een halve graad warmer en kouder
    function turn(by) {
        awake();
        if (_screen == MENU) {
            _selected = (_selected + by + 6) % 6;
        } else if (_screen == DIAL) {
            _target = limit(_target - by * 0.5);
            _adjusted = true;
        }
        WatchUi.requestUpdate();
    }

    // Vegen volgt de vinger: omhoog is de volgende knop, of warmer
    function swipe(up) {
        turn((_screen == DIAL) == up ? -1 : 1);
    }

    function tap(x, y) {
        // De vinger die de app opende mag bij het loslaten niet meteen een knop indrukken
        if (_opened == null || System.getTimer() - _opened < 600) {
            return;
        }
        if (_screen == MENU) {
            for (var i = 0; i < 6; i++) {
                if (near(x, y, SPOT_X[i], SPOT_Y[i], 46)) {
                    // De tv opent meteen: daarmee schakel je nog niets
                    if (i == _selected || i == TV) {
                        _selected = i;
                        run();
                    } else {
                        _selected = i;
                        awake();
                        WatchUi.requestUpdate();
                    }
                    return;
                }
            }
            if (near(x, y, 208, 208, 92)) {
                run();
            }
        } else if (_screen == DIAL && near(x, y, 158, 320, 46)) {
            turn(1);
        } else if (_screen == DIAL && near(x, y, 258, 320, 46)) {
            turn(-1);
        } else if (_screen != DIAL || y < 272) {
            run();
        }
    }

    // Van de verwarming terug naar de knoppen; verder sluit BACK de app
    function back() {
        if (_screen != DIAL) {
            return false;
        }
        _screen = MENU;
        awake();
        WatchUi.requestUpdate();
        return true;
    }

    private function openDial() {
        _screen = DIAL;
        _adjusted = false;
        followHeating();
    }

    // --- De afstandsbediening ---

    private function openRemote() {
        _tick.stop();
        _pause.stop();
        _remote = new RemoteView(_house, _link);
        WatchUi.pushView(_remote, new RemoteDelegate(_remote), WatchUi.SLIDE_IMMEDIATE);
    }

    // Terug met BACK. Sloot het horloge hem zelf, na een swipe naar rechts, dan gaat hij meteen weer open
    private function returned() {
        var soon = _reopened != null && System.getTimer() - _reopened < 1000;
        if (_remote.closed || soon) {
            _remote = null;
            _link.answer = method(:onAnswer);
            awake();
            if (!_house.fresh && !_link.isLooking()) {
                _link.look();
            }
        } else {
            _reopened = System.getTimer();
            later(:reopen, 50);
        }
    }

    function reopen() as Void {
        WatchUi.pushView(_remote, new RemoteDelegate(_remote), WatchUi.SLIDE_IMMEDIATE);
    }

    private function submit() {
        _screen = SENDING;
        _began = System.getTimer();
        _tick.stop();
        _tick.start(method(:onTick), 50, true);
        later(:onSilence, PATIENCE);
        // Als laatste: zonder telefoon komt het antwoord al voordat deze regel klaar is
        _link.press(CODES[_selected], _selected == HEATING ? {"temperature" => _target} : {});
    }

    private function limit(value) {
        return value < COLDEST ? COLDEST : (value > WARMEST ? WARMEST : value);
    }

    // Begint bij wat de verwarming nu doet, tot je zelf iets kiest
    private function followHeating() {
        var set = _house.degrees(F_HEATING);
        if (set != null && !_adjusted) {
            _target = limit(Math.round(set * 2) / 2.0);
        }
    }

    // --- Tijd ---

    function onTick() as Void {
        WatchUi.requestUpdate();
    }

    // Zonder aanraking sluit de app zichzelf
    private function awake() {
        later(:leave, IDLE);
    }

    private function later(what, time) {
        _pause.stop();
        _pause.start(method(what), time, false);
    }

    function leave() as Void {
        System.exit();
    }

    function onSilence() as Void {
        _link.forget();
        onAnswer(PRESSED, Communications.NETWORK_REQUEST_TIMED_OUT, null);
    }

    // --- Antwoord van Home Assistant ---

    function onAnswer(about, code, data) {
        // Van de afstandsbediening kan nog iets nakomen; dat is hier niet meer van belang
        if (about == TYPED) {
            return;
        }
        if (_screen == SENDING && _link.isDone(code)) {
            finish();
        } else if (_screen == SENDING || code != 200) {
            fail(code, data);
        } else {
            _house.read(data);
            followHeating();
        }
        WatchUi.requestUpdate();
    }

    private function finish() {
        _tick.stop();
        _word = confirmation();
        _screen = DONE;
        buzz(1);
        later(:leave, GOODBYE);
    }

    private function fail(code, data) {
        var pressed = _screen == SENDING;
        _tick.stop();
        _screen = PROBLEM;
        explain(code, data, pressed);
        awake();
    }

    private function confirmation() {
        if (_selected == LIGHTS) {
            return !_house.fresh ? NAMES[LIGHTS] : (_house.isLit() ? "Lights off" : "Lights on");
        } else if (_selected == HEATING) {
            return exact(_target);
        }
        return _selected == ARRIVE ? "Welcome" : (_selected == SLEEP ? "Good night" : "See you");
    }

    // De regel onder de naam; leeg zolang het horloge het niet zeker weet
    private function note(i) {
        if (!_house.isKnown() || (!_house.fresh && (i == TV || i == LIGHTS || i == HEATING))) {
            return "";
        }
        if (i == TV) {
            return _house.isTvOn() ? "On" : (_house.tv().equals("off") ? "Off" : "Offline");
        } else if (i == LIGHTS) {
            return _house.isLit() ? "On" : "Off";
        } else if (i == HEATING) {
            return exact(_house.degrees(F_HEATING));
        } else if (i == ARRIVE) {
            return (_house.isDark() ? "Lights, " : "") + rounded(_house.degrees(F_HOME));
        }
        return "All off, " + rounded(_house.degrees(i == SLEEP ? F_SLEEP : F_AWAY));
    }

    private function exact(value) {
        return value == null ? "--°" : value.format("%.1f") + "°";
    }

    // 17 graden zonder komma, 17,5 graden met
    private function rounded(value) {
        if (value == null) {
            return "--°";
        }
        var tenths = Math.round(value * 10).toNumber();
        return tenths % 10 == 0 ? (tenths / 10).format("%d") + "°" : exact(value);
    }

    // --- Tekenen ---

    function onUpdate(dc) {
        clear(dc);
        if (_screen == MENU) {
            drawMenu(dc);
        } else if (_screen == DIAL) {
            drawDial(dc);
        } else if (_screen == SENDING) {
            // De ring loopt vol zonder ooit aan te komen; het antwoord maakt hem af
            var clock = System.getClockTime();
            var from = Math.round((clock.hour + clock.min / 60.0 - 12) * 15).toNumber();
            var part = 1 - Math.pow(Math.E, (_began - System.getTimer()) / 1200.0);
            drawSign(dc, from, from + (part * 350).toNumber(), CHOSEN, ICONS[_selected], NAMES[_selected], "Sending", "");
        } else if (_screen == DONE) {
            drawSign(dc, 0, 360, GOOD, MARK_DONE, _word, "Done", "");
        } else {
            drawProblem(dc);
        }
    }

    private function drawMenu(dc) {
        _ring.draw(dc);
        for (var i = 0; i < 6; i++) {
            var accent = i == LIGHTS && _house.isLit() ? LAMP : (i == TV && _house.isTvOn() ? TV_ON : null);
            var chosen = i == _selected;
            drawButton(dc, SPOT_X[i], SPOT_Y[i], 40, chosen ? (accent == null ? CHOSEN : accent) : BUTTON, ICONS[i], chosen ? INK : (accent == null ? ICON : accent));
        }
        write(dc, 175, _titleFont, NAMES[_selected], Graphics.COLOR_WHITE);
        write(dc, 230, _textFont, note(_selected), QUIET);
    }

    private function drawDial(dc) {
        var degrees = Math.round(270 * (_target - COLDEST) / (WARMEST - COLDEST)).toNumber() - 135;
        Rim.arc(dc, -135, 135, TRACK);
        Rim.arc(dc, -135, degrees, WARM);
        Rim.dot(dc, degrees, 16, 10, WARM_DOT);
        write(dc, 81, _smallFont, NAMES[HEATING], HEADING);
        write(dc, 135, _tempFont, exact(_target), Graphics.COLOR_WHITE);
        if (_house.fresh) {
            write(dc, 226, _smallFont, exact(_house.degrees(F_INSIDE)) + " inside", QUIET);
        }
        drawButton(dc, 158, 320, 36, BUTTON, ICON_LOWER, CHOSEN);
        drawButton(dc, 258, 320, 36, BUTTON, ICON_HIGHER, CHOSEN);
    }
}
