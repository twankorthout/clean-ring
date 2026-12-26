import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

// Tekst op het scherm
const DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

// Kleuren van de ring: nacht, gloed, goud, dag
const RING_NIGHT = 0x3A49A3;
const RING_GLOW = 0xFF8657;
const RING_GOLD = 0xFFDCA6;
const RING_DAY = 0xA9DCFF;

// Kleuren van de tekst
const TIME_COLOR = 0xFFFFFF;
const DATE_COLOR = 0xC3CDF5;
const SUN_COLOR = 0xA7B3F0;
const DATA_COLOR = 0xDFE4FF;
const ICON_COLOR = 0x8D99D6;

// De stip: zon overdag, maan 's nachts
const DOT_SUN = 0xFFD23F;
const DOT_MOON = 0xF3F5FF;

// Always-on: alleen grijs
const AOD_TIME = 0xC4C4C4;
const AOD_DATE = 0x808080;
const AOD_ARC = 0x8F8F8F;
const AOD_ARC_END = 0x4E4E4E;
const AOD_DOT = 0xD0D0D0;

// Always-on schuift elke minuut een paar pixels, tegen inbranden
const SHIFT_X = [0, 2, -1, -2, 1];
const SHIFT_Y = [0, 1, 2, -1, -2];

// Maten voor het scherm van 416 x 416
const RING_RADIUS = 197;
const DATE_TOP = 93;
const TIME_TOP = 147;
const SUN_TOP = 235;
const DATA_TOP = 283;
const HEART = "<";
const SHOE = ">";
const ICON_GAP = 6;
const ITEM_GAP = 21;

class CleanRingView extends WatchUi.WatchFace {

    private var _timeFont;
    private var _dateFont;
    private var _sunFont;
    private var _dataFont;
    private var _asleep = false;

    // Plaats voor de zontijden: midden-Nederland, tot het horloge een plaats kent
    private var _lat = 52.1;
    private var _lon = 5.1;
    private var _checked = 0;

    // Zontijden in uren na middernacht
    private var _day = -1;
    private var _offset = 0;
    private var _dawn = 0.0;
    private var _rise = 0.0;
    private var _set = 0.0;
    private var _dusk = 0.0;
    private var _nextRise = 0.0;

    function initialize() {
        WatchFace.initialize();
        var saved = Application.Storage.getValue("place");
        if (saved != null) {
            _lat = saved[0];
            _lon = saved[1];
        }
    }

    function onLayout(dc as Dc) as Void {
        _timeFont = WatchUi.loadResource(Rez.Fonts.TimeFont);
        _dateFont = WatchUi.loadResource(Rez.Fonts.DateFont);
        _sunFont = WatchUi.loadResource(Rez.Fonts.SunFont);
        _dataFont = WatchUi.loadResource(Rez.Fonts.DataFont);
    }

    function onShow() as Void {
        _asleep = (System has :getDisplayMode) && System.getDisplayMode() == System.DISPLAY_MODE_LOW_POWER;
    }

    function onEnterSleep() as Void {
        _asleep = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _asleep = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        var clock = System.getClockTime();
        var hours = clock.hour + clock.min / 60.0;
        updateSun(clock);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);

        if (_asleep) {
            drawAlwaysOn(dc, clock, hours);
        } else {
            drawActive(dc, clock, hours);
        }
    }

    private function drawActive(dc, clock, hours) {
        var x = dc.getWidth() / 2;
        var y = dc.getHeight() / 2;
        var light = hours >= _rise && hours < _set;

        dc.setPenWidth(4);
        dc.setColor(RING_NIGHT, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(x, y, RING_RADIUS);
        drawArcs(dc, x, y, _dawn, _dusk);
        drawDot(dc, x, y, hours, 14, 8, light ? DOT_SUN : DOT_MOON);

        drawLine(dc, x, DATE_TOP, _dateFont, dateText(), DATE_COLOR);
        drawLine(dc, x, TIME_TOP, _timeFont, clockText(clock.hour, clock.min), TIME_COLOR);

        var sun = "sunrise " + hoursText(_nextRise);
        if (hours < _rise) {
            sun = "sunrise " + hoursText(_rise);
        } else if (light) {
            sun = "sunset " + hoursText(_set);
        }
        drawLine(dc, x, SUN_TOP, _sunFont, sun, SUN_COLOR);
        drawData(dc, x);
    }

    private function drawAlwaysOn(dc, clock, hours) {
        var step = clock.min % 5;
        var x = dc.getWidth() / 2 + SHIFT_X[step];
        var y = dc.getHeight() / 2 + SHIFT_Y[step];

        dc.setPenWidth(2);
        drawArcs(dc, x, y, _rise, _set);
        drawDot(dc, x, y, hours, 13, 7, AOD_DOT);
        drawLine(dc, x, DATE_TOP + SHIFT_Y[step], _dateFont, dateText(), AOD_DATE);
        drawLine(dc, x, TIME_TOP + SHIFT_Y[step], _timeFont, clockText(clock.hour, clock.min), AOD_TIME);
    }

    // Tekent de ring tussen twee tijdstippen, per graad de juiste kleur; gelijke kleuren in een keer
    private function drawArcs(dc, x, y, from, to) {
        var last = Math.round((to - 12) * 15).toNumber();
        var start = Math.round((from - 12) * 15).toNumber();
        var color = toneAt(start);
        for (var i = start + 1; i <= last; i++) {
            var next = i < last ? toneAt(i) : -1;
            if (next != color) {
                // 1 graad overlap, zodat er geen naden in de ring zitten
                dc.setColor(color, Graphics.COLOR_TRANSPARENT);
                dc.drawArc(x, y, RING_RADIUS, Graphics.ARC_CLOCKWISE, compass(start), compass(i < last ? i + 1 : i));
                start = i;
                color = next;
            }
        }
    }

    // Van graden met de klok mee vanaf boven naar de graden van drawArc
    private function compass(degrees) {
        return (90 - degrees + 720) % 360;
    }

    // Kleur van de ring op een bepaald aantal graden vanaf boven (boven = 12 uur 's middags)
    private function toneAt(degrees) {
        var h = 12 + (degrees + 0.5) / 15;
        var morning = h < (_rise + _set) / 2;
        var into = morning ? h - _rise : _set - h;
        if (_asleep) {
            return into < 1.3 ? mix(AOD_ARC_END, AOD_ARC, into / 1.3) : AOD_ARC;
        }
        var dusk = morning ? _rise - _dawn : _dusk - _set;
        if (into < 0) {
            return mix(RING_NIGHT, RING_GLOW, 1 + into / dusk);
        } else if (into < 0.5) {
            return mix(RING_GLOW, RING_GOLD, into / 0.5);
        } else if (into < 1.3) {
            return mix(RING_GOLD, RING_DAY, (into - 0.5) / 0.8);
        }
        return RING_DAY;
    }

    private function mix(a, b, part) {
        if (part < 0) {
            part = 0;
        } else if (part > 1) {
            part = 1;
        }
        var red = blend((a >> 16) & 0xFF, (b >> 16) & 0xFF, part);
        var green = blend((a >> 8) & 0xFF, (b >> 8) & 0xFF, part);
        var blue = blend(a & 0xFF, b & 0xFF, part);
        return (red << 16) | (green << 8) | blue;
    }

    private function blend(p, q, part) {
        return (p + (q - p) * part + 0.5).toNumber();
    }

    // De stip op de ring, met een zwarte rand eromheen
    private function drawDot(dc, x, y, hours, outer, inner, color) {
        var angle = (hours - 12) * Math.PI / 12;
        var dotX = Math.round(x + RING_RADIUS * Math.sin(angle)).toNumber();
        var dotY = Math.round(y - RING_RADIUS * Math.cos(angle)).toNumber();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(dotX, dotY, outer);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(dotX, dotY, inner);
    }

    private function drawLine(dc, x, top, font, text, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, top, font, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Hartslag, stappen en batterij op een regel, samen gecentreerd
    private function drawData(dc, x) {
        var heart = heartText();
        var steps = stepsText();
        var battery = Math.round(System.getSystemStats().battery).toNumber().format("%d") + "%";
        var heartWidth = dc.getTextWidthInPixels(HEART, _dataFont) + ICON_GAP + dc.getTextWidthInPixels(heart, _dataFont);
        var stepsWidth = dc.getTextWidthInPixels(SHOE, _dataFont) + ICON_GAP + dc.getTextWidthInPixels(steps, _dataFont);
        var batteryWidth = dc.getTextWidthInPixels(battery, _dataFont);
        var left = x - (heartWidth + stepsWidth + batteryWidth + 2 * ITEM_GAP) / 2;

        drawItem(dc, left, HEART, heart);
        drawItem(dc, left + heartWidth + ITEM_GAP, SHOE, steps);
        dc.drawText(left + heartWidth + stepsWidth + 2 * ITEM_GAP, DATA_TOP, _dataFont, battery, Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function drawItem(dc, left, icon, text) {
        dc.setColor(ICON_COLOR, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left, DATA_TOP, _dataFont, icon, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(DATA_COLOR, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + dc.getTextWidthInPixels(icon, _dataFont) + ICON_GAP, DATA_TOP, _dataFont, text, Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function heartText() {
        var activity = Activity.getActivityInfo();
        if (activity != null && activity.currentHeartRate != null) {
            return activity.currentHeartRate.format("%d");
        }
        var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (sample != null && sample.heartRate != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
            return sample.heartRate.format("%d");
        }
        return "--";
    }

    private function stepsText() {
        var steps = ActivityMonitor.getInfo().steps;
        if (steps == null) {
            return "--";
        }
        if (steps < 1000) {
            return steps.format("%d");
        }
        return (steps / 1000).toNumber().format("%d") + "," + (steps % 1000).format("%03d");
    }

    private function dateText() {
        var date = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        return DAYS[date.day_of_week - 1] + " " + date.day.format("%d") + " " + MONTHS[date.month - 1];
    }

    private function hoursText(hours) {
        var minutes = Math.round(hours * 60).toNumber();
        return clockText((minutes / 60).toNumber() % 24, minutes % 60);
    }

    // Volgt de 12- of 24-uursinstelling van het horloge
    private function clockText(hour, minute) {
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return hour.format("%02d") + ":" + minute.format("%02d");
    }

    // Rekent de zontijden opnieuw uit bij een nieuwe dag, tijdzone of plaats
    private function updateSun(clock) {
        var now = Time.now().value();
        var offset = clock.hour * 3600 + clock.min * 60 + clock.sec - now % 86400;
        if (offset < -43200) {
            offset += 86400;
        } else if (offset > 50400) {
            offset -= 86400;
        }
        offset = Math.round(offset / 900.0).toNumber() * 900;
        var day = ((now + offset) / 86400).toNumber();

        var moved = readPlace(now);
        if (day == _day && offset == _offset && !moved) {
            return;
        }
        _day = day;
        _offset = offset;
        var sun = sunTimes(day, -0.83);
        var twilight = sunTimes(day, -6.0);
        _rise = sun[0];
        _set = sun[1];
        _dawn = twilight[0];
        _dusk = twilight[1];
        _nextRise = sunTimes(day + 1, -0.83)[0];
    }

    // Kijkt hooguit elke tien minuten of het horloge een nieuwe plaats kent
    private function readPlace(now) {
        if (now - _checked < 600) {
            return false;
        }
        _checked = now;
        var place = null;
        var weather = Weather.getCurrentConditions();
        if (weather != null) {
            place = weather.observationLocationPosition;
        }
        if (place == null) {
            var activity = Activity.getActivityInfo();
            if (activity != null) {
                place = activity.currentLocation;
            }
        }
        if (place == null) {
            return false;
        }
        var degrees = place.toDegrees();
        var lat = degrees[0].toFloat();
        var lon = degrees[1].toFloat();
        // 0,0 en 180,180 betekenen dat het horloge zijn plaats niet kent
        if (lat.abs() > 89 || (lat.abs() < 0.01 && lon.abs() < 0.01)) {
            return false;
        }
        if ((lat - _lat).abs() < 0.05 && (lon - _lon).abs() < 0.05) {
            return false;
        }
        _lat = lat;
        _lon = lon;
        Application.Storage.setValue("place", [lat, lon]);
        return true;
    }

    // Tijdstippen waarop de zon de hoogte 'height' passeert, in uren na middernacht (lokale tijd)
    private function sunTimes(day, height) {
        var rad = Math.PI / 180;
        var n = day - 10957 - _lon / 360.0d;
        var anomaly = (357.5291d + 0.98560028d * n) * rad;
        var longitude = anomaly + (1.9148d * Math.sin(anomaly) + 0.02d * Math.sin(2 * anomaly) + 282.9372d + 0.00004707d * n) * rad;
        var noon = n + 0.0053d * Math.sin(anomaly) - 0.0069d * Math.sin(2 * longitude);
        var sinDeclination = Math.sin(longitude) * Math.sin(23.44d * rad);
        var cosDeclination = Math.sqrt(1 - sinDeclination * sinDeclination);
        var cosHalf = (Math.sin(height * rad) - Math.sin(_lat * rad) * sinDeclination) / (Math.cos(_lat * rad) * cosDeclination);
        if (cosHalf > 1) {
            cosHalf = 1.0d;
        } else if (cosHalf < -1) {
            cosHalf = -1.0d;
        }
        var half = Math.acos(cosHalf) / (2 * Math.PI);
        var midnight = 946728000 - day * 86400 + _offset;
        return [((midnight + (noon - half) * 86400) / 3600).toFloat(), ((midnight + (noon + half) * 86400) / 3600).toFloat()];
    }
}
