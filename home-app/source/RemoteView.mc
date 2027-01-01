import Toybox.Attention;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// De zes knoppen rond OK, met de klok mee vanaf rechtsboven
const BACK = 0;
const LOUDER = 1;
const VOD = 2;
const YOUTUBE = 3;
const SOFTER = 4;
const POWER = 5;
const PLACE_X = [277, 346, 277, 139, 70, 139];
const PLACE_Y = [88, 208, 328, 328, 208, 88];

// Het midden: OK, of Home na een druk op START
const CENTER = 6;
const HOME_KEY = 7;

// Iconen in de lettertypen icons (knoppen) en arrows (richtingen)
const KEY_ICONS = ["J", "L", null, null, "K", "I"];
const ARROWS = ["A", "B", "C", "D"];

// De vier richtingen heten in script.horloge net zo; de volgorde is die van Garmins swipes
const WAYS = ["up", "right", "down", "left"];

// Zoveel punten ver is de richting van een veeg meteen duidelijk. Een korte veeg telt pas
// als je loslaat of je vinger stil laat liggen
const FAR = 20;
const SHORT = 12;

// Tijden in milliseconden
const REST = 120;
const HOLD_AFTER = 350;
const STEP = 200;
const ECHO = 300;
const REMOTE_IDLE = 600000;

// De afstandsbediening van de tv. Een swipe is een klik in die richting, waar je ook begint;
// laat je je vinger liggen, dan blijft de toets op de tv ingedrukt tot je loslaat.
class RemoteView extends Page {

    // Dingen die straks moeten gebeuren
    enum { AIM, HOLD, CALM, LOOK, SILENCE, SLEEPY }

    // Zelf gesloten, met BACK? En is hij gebruikt sinds hij voor het laatst open ging?
    var closed = false;
    var used = true;

    private var _house;
    private var _link;
    private var _clock = new Timer.Timer();
    private var _plans = [null, null, null, null, null, null];
    private var _wordFont;
    private var _numberFont;
    private var _labelFont;
    private var _arrowFont;
    private var _screenIcon;

    // Waar de vinger begon en het laatst was, welke richting hij vasthoudt en sinds wanneer
    // de toets op de tv ingedrukt is
    private var _from = null;
    private var _at = null;
    private var _down = null;
    private var _heldSince = null;

    // Ligt de vinger er nog op, gaf dit slepen al een richting, en wanneer was de laatste beweging?
    private var _dragging = false;
    private var _counted = false;
    private var _dragged = null;

    // Na het slepen meldt Garmin dezelfde beweging nog eens als swipe. Tot dit moment telt die niet
    private var _echo = System.getTimer();

    // Wat er oplicht: een richting of een knop
    private var _way = null;
    private var _lit = null;

    // Kijkt hij opnieuw na een melding?
    private var _retrying = false;

    function initialize(house, link) {
        Page.initialize();
        _house = house;
        _link = link;
        _link.answer = method(:onAnswer);
    }

    function onLayout(dc) {
        Page.onLayout(dc);
        _wordFont = WatchUi.loadResource(Rez.Fonts.WordFont);
        _numberFont = WatchUi.loadResource(Rez.Fonts.NumberFont);
        _labelFont = WatchUi.loadResource(Rez.Fonts.LabelFont);
        _arrowFont = WatchUi.loadResource(Rez.Fonts.ArrowFont);
        _screenIcon = WatchUi.loadResource(Rez.Drawables.YouTubeIcon);
    }

    function onShow() {
        plan(SLEEPY, REMOTE_IDLE);
        if (!_house.fresh && !_link.isLooking()) {
            _link.look();
        }
    }

    function onHide() {
        letGo();
    }

    // --- Swipen ---

    // De vinger sleept over het scherm: begin, onderweg of losgelaten
    function drag(kind, x, y) {
        used = true;
        _dragged = System.getTimer();
        if (kind == WatchUi.DRAG_TYPE_START) {
            letGo();
            _from = [x, y];
            _dragging = true;
            _counted = false;
        } else if (_from != null) {
            _at = [x, y];
            if (!near(x, y, _from[0], _from[1], kind == WatchUi.DRAG_TYPE_STOP ? SHORT : FAR)) {
                aim();
            } else {
                // Een vinger die op een knop blijft liggen schuift ook wel eens een stukje
                plan(AIM, near(x, y, _from[0], _from[1], SHORT) || keyAt(_from[0], _from[1]) != null ? null : REST);
            }
        }
        if (kind == WatchUi.DRAG_TYPE_STOP) {
            _from = null;
            _dragging = false;
            if (_counted) {
                _echo = _dragged + ECHO;
            }
            letGo();
        }
    }

    // De richting is bekend: de toets gaat omlaag
    private function aim() {
        var right = _at[0] - _from[0];
        var down = _at[1] - _from[1];
        _from = null;
        _counted = true;
        plan(AIM, null);
        hold(right.abs() > down.abs() ? (right > 0 ? 1 : 3) : (down > 0 ? 2 : 0));
    }

    function wasDragged() {
        return _dragged != null && System.getTimer() - _dragged < 1000;
    }

    // Een swipe zoals Garmin hem meldt. Nodig voor een heel snelle veeg, die geen slepen geeft
    function swipe(way) {
        used = true;
        var now = System.getTimer();
        if (_dragging ? _counted : now - _echo < 0) {
            return;
        }
        _from = null;
        _counted = true;
        _echo = now + ECHO;
        hold(way);
        letGo();
    }

    private function hold(way) {
        if (_problem != null || _house.isTvOff()) {
            return;
        }
        _down = way;
        _way = way;
        _lit = null;
        _heldSince = null;
        plan(CALM, null);
        plan(HOLD, HOLD_AFTER);
        tick();
    }

    // Kort vast is een klik; lang vast laat de toets op de tv nu weer los
    private function letGo() {
        if (_down == null) {
            return;
        }
        var key = WAYS[_down];
        _down = null;
        plan(HOLD, null);
        if (_heldSince == null) {
            type(key);
        } else {
            plan(SILENCE, PATIENCE);
            _link.release(key, 2 + (System.getTimer() - _heldSince) / STEP);
            _heldSince = null;
        }
        plan(CALM, 300);
        WatchUi.requestUpdate();
    }

    // --- Knoppen ---

    function tap(x, y) {
        if (_problem != null) {
            retry();
            return;
        }
        var key = keyAt(x, y);
        if (key != null) {
            press(key);
        } else if (near(x, y, 208, 208, 78)) {
            if (_house.isTvOff()) {
                turnOn();
            } else {
                type("ok");
                light(CENTER, 350);
            }
        }
    }

    // Welke van de zes knoppen ligt hier?
    private function keyAt(x, y) {
        for (var i = 0; i < 6; i++) {
            if (near(x, y, PLACE_X[i], PLACE_Y[i], 46)) {
                return i;
            }
        }
        return null;
    }

    // START is Home op de tv, en zet hem aan als hij uit staat
    function home() {
        if (_problem != null) {
            retry();
        } else if (_house.isTvOff()) {
            turnOn();
        } else {
            type("home");
            light(HOME_KEY, 700);
        }
    }

    function turnVolume(by) {
        if (_problem != null || _house.isTvOff()) {
            return;
        }
        _house.turnVolume(by);
        type(by > 0 ? "louder" : "softer");
        light(by > 0 ? LOUDER : SOFTER, 1500);
        plan(LOOK, 1500);
    }

    function close() {
        letGo();
        closed = true;
        for (var i = 0; i < _plans.size(); i++) {
            _plans[i] = null;
        }
        _clock.stop();
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
    }

    private function press(i) {
        if (i == POWER && !_house.fresh) {
            // Nog niet bekend of de tv aan staat
            type("power");
            light(POWER, 500);
            plan(LOOK, 5000);
        } else if (i == POWER && _house.isTvOff()) {
            turnOn();
        } else if (i == POWER) {
            _house.setTv(false);
            type("off");
            light(POWER, 500);
            plan(LOOK, 5000);
        } else if (i == YOUTUBE || i == VOD) {
            _house.setTv(true);
            type(i == VOD ? "vod" : "youtube");
            light(i, 1200);
            plan(LOOK, 5000);
        } else if (_house.isTvOff()) {
            return;
        } else if (i == BACK) {
            type("back");
            light(BACK, 350);
        } else {
            turnVolume(i == LOUDER ? 1 : -1);
        }
    }

    private function turnOn() {
        _house.setTv(true);
        type("on");
        light(POWER, 500);
        plan(LOOK, 5000);
    }

    private function light(what, time) {
        _lit = what;
        _way = null;
        plan(CALM, time);
        tick();
    }

    // Een korte trilling: de druk is aangekomen
    private function tick() {
        plan(SLEEPY, REMOTE_IDLE);
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(40, 30)]);
        }
        WatchUi.requestUpdate();
    }

    // --- Tijd ---

    // Zet iets klaar voor straks, of haalt het weg. Een timer volstaat: die gaat af bij het eerste
    private function plan(what, wait) {
        _plans[what] = wait == null ? null : System.getTimer() + wait;
        arm();
    }

    private function arm() {
        var now = System.getTimer();
        var first = null;
        for (var i = 0; i < _plans.size(); i++) {
            if (_plans[i] != null && (first == null || _plans[i] - now < first)) {
                first = _plans[i] - now;
            }
        }
        _clock.stop();
        if (first != null && !closed) {
            _clock.start(method(:onClock), first < 50 ? 50 : first, false);
        }
    }

    function onClock() as Void {
        var now = System.getTimer();
        for (var i = 0; i < _plans.size(); i++) {
            if (_plans[i] != null && _plans[i] - now <= 0) {
                _plans[i] = null;
                happen(i);
            }
        }
        arm();
        WatchUi.requestUpdate();
    }

    private function happen(what) {
        if (what == AIM) {
            if (_from != null) {
                aim();
            }
        } else if (what == HOLD) {
            _heldSince = System.getTimer();
            type(WAYS[_down] + "+");
            tick();
        } else if (what == CALM) {
            // YouTube en Vod blijven staan tot Home Assistant klaar is met openen
            if (_link.isTyping() && (_lit == YOUTUBE || _lit == VOD)) {
                plan(CALM, 300);
            } else {
                _lit = null;
                _way = null;
            }
        } else if (what == LOOK) {
            if (_link.isTyping()) {
                plan(LOOK, 700);
            } else {
                _link.look();
            }
        } else if (what == SILENCE) {
            _link.stopTyping();
            onAnswer(TYPED, Communications.NETWORK_REQUEST_TIMED_OUT, null);
        } else {
            System.exit();
        }
    }

    // --- Home Assistant ---

    private function type(key) {
        plan(SILENCE, PATIENCE);
        _link.type(key);
    }

    private function retry() {
        _problem = null;
        _retrying = true;
        plan(SLEEPY, REMOTE_IDLE);
        _link.look();
        WatchUi.requestUpdate();
    }

    function onAnswer(about, code, data) {
        if (about == TYPED) {
            plan(SILENCE, _link.isTyping() ? PATIENCE : null);
            if (!_link.isDone(code)) {
                _down = null;
                _heldSince = null;
                _way = null;
                _lit = null;
                plan(HOLD, null);
                explain(code, data, true);
            }
        } else if (code != 200 && _retrying) {
            explain(code, data, false);
        } else if (code == 200 && _plans[LOOK] == null) {
            // Staat er al een nieuwe blik klaar, dan is deze stand van voor je laatste druk
            _house.read(data);
        }
        _retrying = false;
        WatchUi.requestUpdate();
    }

    // --- Tekenen ---

    function onUpdate(dc) {
        clear(dc);
        if (_problem != null) {
            drawProblem(dc);
            return;
        }
        var off = _house.isTvOff();
        var loud = _lit == LOUDER || _lit == SOFTER;
        var volume = _house.volume();
        if (loud) {
            Rim.arc(dc, -135, 135, TRACK);
            if (volume != null) {
                Rim.arc(dc, -135, -135 + Math.round(2.7 * volume).toNumber(), ICON);
            }
        } else {
            drawTrack(dc);
            if (_way != null) {
                var wide = _heldSince != null ? 42 : 24;
                Rim.arc(dc, _way * 90 - wide, _way * 90 + wide, CHOSEN);
            }
        }
        for (var i = 0; i < 6; i++) {
            drawKey(dc, i, off);
        }
        if (loud) {
            drawWords(dc, 146, _numberFont, volume == null ? (_lit == LOUDER ? "+" : "−") : volume.toString(), 232, "Volume");
        } else if (_lit == YOUTUBE) {
            drawWords(dc, 166, _wordFont, "YouTube", 216, "Opening");
        } else if (_lit == VOD) {
            drawWords(dc, 162, _titleFont, "Vod", 219, "Opening");
        } else if (off) {
            drawWords(dc, 162, _titleFont, "Off", 219, "Tap to turn on");
        } else {
            drawCenter(dc);
        }
    }

    private function drawKey(dc, i, off) {
        var x = PLACE_X[i];
        var y = PLACE_Y[i];
        if (i == YOUTUBE || i == VOD) {
            drawDisc(dc, x, y, 40, BUTTON);
            if (_lit == i) {
                dc.setPenWidth(4);
                dc.setColor(CHOSEN, Graphics.COLOR_TRANSPARENT);
                dc.drawCircle(x, y, 38);
            }
            if (i == YOUTUBE) {
                dc.drawBitmap(x - _screenIcon.getWidth() / 2, y - _screenIcon.getHeight() / 2, _screenIcon);
            } else {
                dc.setColor(_lit == i ? CHOSEN : ICON, Graphics.COLOR_TRANSPARENT);
                dc.drawText(x, y - 17, _labelFont, "Vod", Graphics.TEXT_JUSTIFY_CENTER);
            }
            return;
        }
        var bright = _lit == i || (i == POWER && off);
        drawButton(dc, x, y, 40, bright ? CHOSEN : BUTTON, KEY_ICONS[i], bright ? INK : (off ? FAINT : ICON));
    }

    private function drawCenter(dc) {
        var full = _heldSince != null || _lit == CENTER || _lit == HOME_KEY;
        var color = full ? INK : CHOSEN;
        drawDisc(dc, 208, 208, 72, full ? CHOSEN : BUTTON);
        if (_way != null) {
            write(dc, 166, _arrowFont, ARROWS[_way], color);
        } else if (_lit == HOME_KEY) {
            write(dc, 183, _wordFont, "Home", color);
        } else {
            write(dc, 179, _titleFont, "OK", color);
        }
    }

    private function drawWords(dc, top, font, title, under, text) {
        write(dc, top, font, title, Graphics.COLOR_WHITE);
        write(dc, under, _textFont, text, QUIET);
    }
}
