import Toybox.Application;
import Toybox.Attention;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// De zes knoppen, met de klok mee vanaf boven: 12, 16, 20, 0, 4 en 8 uur
const VACUUM = 0;
const ARRIVE = 1;
const LIGHTS = 2;
const SLEEP = 3;
const HEATING = 4;
const LEAVE = 5;

// Tekst op het horloge, de naam die Home Assistant krijgt en de plaats op het scherm
const NAMES = ["Vacuum", "I’m home", "Lights", "Sleep", "Heating", "Leaving"];
const CODES = ["vacuum", "home", "lights", "sleep", "heating", "leaving"];
const SPOT_X = [208, 328, 328, 208, 88, 88];
const SPOT_Y = [70, 139, 277, 346, 277, 139];

// Iconen in de lettertypen icons en marks; A tot en met F horen bij de knoppen
const ICONS = ["A", "B", "C", "D", "E", "F"];
const ICON_LOWER = "G";
const ICON_HIGHER = "H";
const MARK_DONE = "G";
const MARK_NO_PHONE = "H";
const MARK_PROBLEM = "I";

// Kleuren
const BUTTON = 0x141830;
const CHOSEN = 0xDFE4FF;
const ICON = 0xA7B3F0;
const INK = 0x0B0D1A;
const QUIET = 0xA7B3F0;
const HEADING = 0xC3CDF5;
const TRACK = 0x1F2650;
const LAMP = 0xFFD23F;
const CLEANING = 0xA9DCFF;
const WARM = 0xFF8657;
const WARM_DOT = 0xFFDCA6;
const GOOD = 0x7FC48A;
const BAD = 0xEE8576;

// Verwarming: van 15 tot 22 graden, per halve graad
const COLDEST = 15.0;
const WARMEST = 22.0;

// Tijden in milliseconden
const IDLE = 30000;
const PATIENCE = 20000;
const GOODBYE = 1700;

class HomeView extends WatchUi.View {

    enum { MENU, DIAL, SENDING, DONE, PROBLEM }

    // Stukjes van de stand in huis, zoals Home Assistant ze stuurt
    enum { F_LIGHTS, F_VACUUM, F_INSIDE, F_HEATING, F_SLEEP, F_AWAY, F_HOME, F_DARK }

    private var _ring;
    private var _link;
    private var _titleFont;
    private var _signFont;
    private var _textFont;
    private var _smallFont;
    private var _tempFont;
    private var _iconFont;
    private var _markFont;
    private var _tick = new Timer.Timer();
    private var _pause = new Timer.Timer();

    private var _screen = MENU;
    private var _selected = 0;
    private var _facts = null;
    private var _fresh = false;
    private var _target = 19.0;
    private var _adjusted = false;
    private var _word = "";
    private var _problem = null;
    private var _began = 0;
    private var _opened = null;

    function initialize() {
        View.initialize();
        _ring = new Ring();
        _link = new HomeLink(method(:onAnswer));
        _facts = split(Application.Storage.getValue("facts"));
        // De knoppen staan vier uur uit elkaar, dus het uur wijst de knop aan die je nu waarschijnlijk wilt
        var clock = System.getClockTime();
        _selected = Math.round((clock.hour + clock.min / 60.0 + 12) / 4).toNumber() % 6;
    }

    function onLayout(dc) {
        _titleFont = WatchUi.loadResource(Rez.Fonts.TitleFont);
        _signFont = WatchUi.loadResource(Rez.Fonts.SignFont);
        _textFont = WatchUi.loadResource(Rez.Fonts.TextFont);
        _smallFont = WatchUi.loadResource(Rez.Fonts.SmallFont);
        _tempFont = WatchUi.loadResource(Rez.Fonts.TempFont);
        _iconFont = WatchUi.loadResource(Rez.Fonts.IconFont);
        _markFont = WatchUi.loadResource(Rez.Fonts.MarkFont);
    }

    function onShow() {
        // Een melding over de app heen mag niets opnieuw laten beginnen
        if (_opened == null) {
            _opened = System.getTimer();
            start();
        }
    }

    // Laat de knoppen zien en vraagt intussen de stand in huis
    function start() {
        _tick.stop();
        _fresh = false;
        _screen = MENU;
        if (!_link.isSet()) {
            report(ICONS[ARRIVE], QUIET, "Set up", "Add address and token", "in the Connect IQ app");
        } else if (!System.getDeviceSettings().phoneConnected) {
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
        if (_screen == MENU && _selected == HEATING) {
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
                    if (i == _selected) {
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

    private function submit() {
        _screen = SENDING;
        _began = System.getTimer();
        _tick.stop();
        _tick.start(method(:onTick), 50, true);
        later(:onSilence, PATIENCE);
        // Als laatste: zonder telefoon komt het antwoord al voordat deze regel klaar is
        _link.press(CODES[_selected], _selected == HEATING ? _target : null);
    }

    private function near(x, y, toX, toY, reach) {
        return (x - toX) * (x - toX) + (y - toY) * (y - toY) < reach * reach;
    }

    private function limit(value) {
        return value < COLDEST ? COLDEST : (value > WARMEST ? WARMEST : value);
    }

    // Begint bij wat de verwarming nu doet, tot je zelf iets kiest
    private function followHeating() {
        var set = _facts == null ? null : _facts[F_HEATING].toFloat();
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
        onAnswer(Communications.NETWORK_REQUEST_TIMED_OUT, null);
    }

    // --- Antwoord van Home Assistant ---

    function onAnswer(code, data) {
        if (_screen == SENDING) {
            // Bij een te lang antwoord heeft Home Assistant het wel gedaan
            if (code == 200 || code == Communications.NETWORK_RESPONSE_TOO_LARGE || code == Communications.NETWORK_RESPONSE_OUT_OF_MEMORY) {
                finish();
            } else {
                fail(code, data);
            }
        } else if (code == 200) {
            var state = data instanceof Lang.Dictionary ? data["state"] : null;
            var facts = split(state);
            if (facts != null) {
                _facts = facts;
                _fresh = true;
                Application.Storage.setValue("facts", state);
                followHeating();
            }
        } else {
            fail(code, data);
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

    // Een antwoord zonder JSON komt binnen als -400, dus ook een geweigerd token kan die code geven
    private function fail(code, data) {
        var pressed = _screen == SENDING;
        _tick.stop();
        if (code == Communications.BLE_CONNECTION_UNAVAILABLE || code == Communications.BLE_HOST_TIMEOUT || !System.getDeviceSettings().phoneConnected) {
            report(MARK_NO_PHONE, BAD, "No phone", "Tap to retry", "");
        } else if (code == 404 && data instanceof Lang.Dictionary) {
            report(MARK_PROBLEM, BAD, "Not found", SENSOR, "in Home Assistant");
        } else if (pressed && (code >= 400 || code == Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE)) {
            report(MARK_PROBLEM, BAD, "Not done", "Check " + SCRIPT, "Code " + code);
        } else if (code == 401 || code == 403) {
            report(MARK_PROBLEM, BAD, "No access", "Check the token", "Code " + code);
        } else if (code == 404 || code == Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE || code == Communications.INVALID_HTTP_HEADER_FIELDS_IN_NETWORK_RESPONSE
            || code == Communications.SECURE_CONNECTION_REQUIRED || code == Communications.UNSUPPORTED_CONTENT_TYPE_IN_RESPONSE) {
            report(MARK_PROBLEM, BAD, "No access", "Check address and token", "Code " + code);
        } else {
            report(MARK_PROBLEM, BAD, "No answer", "Tap to retry", "Code " + code);
        }
        buzz(2);
        awake();
    }

    private function report(mark, color, title, first, second) {
        _screen = PROBLEM;
        _problem = [mark, color, title, first, second];
    }

    private function confirmation() {
        if (_selected == VACUUM) {
            return !_fresh ? NAMES[VACUUM] : (isCleaning() ? "Docking" : "Cleaning");
        } else if (_selected == LIGHTS) {
            return !_fresh ? NAMES[LIGHTS] : (isLit() ? "Lights off" : "Lights on");
        } else if (_selected == HEATING) {
            return exact(_target);
        }
        return _selected == ARRIVE ? "Welcome" : (_selected == SLEEP ? "Good night" : "See you");
    }

    private function buzz(times) {
        if (!(Attention has :vibrate)) {
            return;
        }
        var pattern = [new Attention.VibeProfile(50, 60)];
        for (var i = 1; i < times; i++) {
            pattern.add(new Attention.VibeProfile(0, 90));
            pattern.add(new Attention.VibeProfile(50, 60));
        }
        Attention.vibrate(pattern);
    }

    // --- Stand in huis ---

    // "on|docked|18.5|18.5|17|15|19|1" wordt een rij van acht stukjes; iets anders telt niet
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
        return parts.size() == 8 ? parts : null;
    }

    private function isLit() {
        return _fresh && _facts[F_LIGHTS].equals("on");
    }

    private function isCleaning() {
        return _fresh && _facts[F_VACUUM].equals("cleaning");
    }

    // De regel onder de naam; leeg zolang het horloge het niet zeker weet
    private function note(i) {
        if (_facts == null || (!_fresh && (i == VACUUM || i == LIGHTS || i == HEATING))) {
            return "";
        }
        if (i == VACUUM) {
            var state = _facts[F_VACUUM];
            if (state.equals("unavailable") || state.equals("unknown") || state.equals("")) {
                return "Offline";
            }
            return state.substring(0, 1).toUpper() + state.substring(1, state.length());
        } else if (i == LIGHTS) {
            return isLit() ? "On" : "Off";
        } else if (i == HEATING) {
            return exact(_facts[F_HEATING].toFloat());
        } else if (i == ARRIVE) {
            return (_facts[F_DARK].equals("1") ? "Lights, " : "") + rounded(_facts[F_HOME].toFloat());
        }
        return "All off, " + rounded(_facts[i == SLEEP ? F_SLEEP : F_AWAY].toFloat());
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
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);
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
            drawSign(dc, 0, 360, _problem[1], _problem[0], _problem[2], _problem[3], _problem[4]);
        }
    }

    private function drawMenu(dc) {
        _ring.draw(dc);
        for (var i = 0; i < 6; i++) {
            var accent = i == LIGHTS && isLit() ? LAMP : (i == VACUUM && isCleaning() ? CLEANING : null);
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
        if (_fresh) {
            write(dc, 226, _smallFont, exact(_facts[F_INSIDE].toFloat()) + " inside", QUIET);
        }
        drawButton(dc, 158, 320, 36, BUTTON, ICON_LOWER, CHOSEN);
        drawButton(dc, 258, 320, 36, BUTTON, ICON_HIGHER, CHOSEN);
    }

    // Versturen, gelukt en fout: een ring, een icoon en een paar woorden
    private function drawSign(dc, from, to, color, mark, title, first, second) {
        dc.setPenWidth(4);
        dc.setColor(TRACK, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(208, 208, Rim.RADIUS);
        Rim.arc(dc, from, to, color);
        write(dc, 120, _markFont, mark, color);
        write(dc, 200, _signFont, title, Graphics.COLOR_WHITE);
        write(dc, 267, _textFont, first, QUIET);
        write(dc, 299, _textFont, second, QUIET);
    }

    private function drawButton(dc, x, y, radius, color, icon, iconColor) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, radius);
        dc.setColor(iconColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - 20, _iconFont, icon, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function write(dc, top, font, text, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(208, top, font, text, Graphics.TEXT_JUSTIFY_CENTER);
    }
}
