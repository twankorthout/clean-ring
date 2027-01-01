import Toybox.Attention;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Kleuren
const BUTTON = 0x141830;
const CHOSEN = 0xDFE4FF;
const ICON = 0xA7B3F0;
const FAINT = 0x4A5596;
const INK = 0x0B0D1A;
const QUIET = 0xA7B3F0;
const HEADING = 0xC3CDF5;
const TRACK = 0x1F2650;
const LAMP = 0xFFD23F;
const TV_ON = 0xA9DCFF;
const WARM = 0xFF8657;
const WARM_DOT = 0xFFDCA6;
const GOOD = 0x7FC48A;
const BAD = 0xEE8576;

// Tekens in het lettertype marks
const MARK_DONE = "G";
const MARK_NO_PHONE = "H";
const MARK_PROBLEM = "I";

// Wat de twee schermen delen: letters, knoppen, trillen en vertellen wat er misging
class Page extends WatchUi.View {

    protected var _titleFont;
    protected var _textFont;
    protected var _iconFont;
    protected var _problem = null;

    private var _signFont;
    private var _markFont;

    function initialize() {
        View.initialize();
    }

    function onLayout(dc) {
        _titleFont = WatchUi.loadResource(Rez.Fonts.TitleFont);
        _signFont = WatchUi.loadResource(Rez.Fonts.SignFont);
        _textFont = WatchUi.loadResource(Rez.Fonts.TextFont);
        _iconFont = WatchUi.loadResource(Rez.Fonts.IconFont);
        _markFont = WatchUi.loadResource(Rez.Fonts.MarkFont);
    }

    protected function near(x, y, toX, toY, reach) {
        return (x - toX) * (x - toX) + (y - toY) * (y - toY) < reach * reach;
    }

    protected function report(mark, color, title, first, second) {
        _problem = [mark, color, title, first, second];
    }

    // Een antwoord zonder JSON komt binnen als -400, dus ook een geweigerd token kan die code geven
    protected function explain(code, data, pressed) {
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
    }

    protected function buzz(times) {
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

    // --- Tekenen ---

    protected function clear(dc) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);
    }

    protected function drawTrack(dc) {
        dc.setPenWidth(4);
        dc.setColor(TRACK, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(208, 208, Rim.RADIUS);
    }

    // Versturen, gelukt en fout: een ring, een icoon en een paar woorden
    protected function drawSign(dc, from, to, color, mark, title, first, second) {
        drawTrack(dc);
        Rim.arc(dc, from, to, color);
        write(dc, 120, _markFont, mark, color);
        write(dc, 200, _signFont, title, Graphics.COLOR_WHITE);
        write(dc, 267, _textFont, first, QUIET);
        write(dc, 299, _textFont, second, QUIET);
    }

    protected function drawProblem(dc) {
        drawSign(dc, 0, 360, _problem[1], _problem[0], _problem[2], _problem[3], _problem[4]);
    }

    protected function drawButton(dc, x, y, radius, color, icon, iconColor) {
        drawDisc(dc, x, y, radius, color);
        dc.setColor(iconColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - 20, _iconFont, icon, Graphics.TEXT_JUSTIFY_CENTER);
    }

    protected function drawDisc(dc, x, y, radius, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, radius);
    }

    protected function write(dc, top, font, text, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(208, top, font, text, Graphics.TEXT_JUSTIFY_CENTER);
    }
}
