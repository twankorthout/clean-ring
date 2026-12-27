import Toybox.Activity;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;

// Vormen op de rand van het ronde scherm; graden tellen met de klok mee vanaf boven
module Rim {

    const RADIUS = 197;

    // Een stip met een zwarte rand
    function dot(dc, degrees, outer, inner, color) {
        var at = spot(degrees);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(at[0], at[1], outer);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(at[0], at[1], inner);
    }

    // Een boog met ronde uiteinden, of de hele cirkel
    function arc(dc, from, to, color) {
        dc.setPenWidth(6);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (to - from >= 360) {
            dc.drawCircle(208, 208, RADIUS);
            return;
        }
        if (to > from) {
            dc.drawArc(208, 208, RADIUS, Graphics.ARC_CLOCKWISE, compass(from), compass(to));
        }
        var start = spot(from);
        var end = spot(to);
        dc.fillCircle(start[0], start[1], 3);
        dc.fillCircle(end[0], end[1], 3);
    }

    function spot(degrees) {
        var angle = Math.toRadians(degrees);
        return [Math.round(208 + RADIUS * Math.sin(angle)).toNumber(), Math.round(208 - RADIUS * Math.cos(angle)).toNumber()];
    }

    // Naar de graden van drawArc
    function compass(degrees) {
        return (90 - degrees + 720) % 360;
    }
}

// De ring van Clean Ring: een etmaal met 12 uur bovenaan, en een stip op het moment van nu
class Ring {

    // Kleuren van de ring en de stip, gelijk aan de wijzerplaat
    private const NIGHT = 0x3A49A3;
    private const GLOW = 0xFF8657;
    private const GOLD = 0xFFDCA6;
    private const DAY = 0xA9DCFF;
    private const DOT_SUN = 0xFFD23F;
    private const DOT_MOON = 0xF3F5FF;

    // Midden-Nederland, tot het horloge een plaats kent
    private var _lat = 52.1;
    private var _lon = 5.1;

    // Zontijden in uren na middernacht
    private var _dawn;
    private var _rise;
    private var _set;
    private var _dusk;

    function initialize() {
        readPlace();
        var clock = System.getClockTime();
        var now = Time.now().value();
        var offset = clock.hour * 3600 + clock.min * 60 + clock.sec - now % 86400;
        if (offset < -43200) {
            offset += 86400;
        } else if (offset > 50400) {
            offset -= 86400;
        }
        offset = Math.round(offset / 900.0).toNumber() * 900;
        var day = ((now + offset) / 86400).toNumber();
        var sun = sunTimes(day, offset, -0.83);
        var twilight = sunTimes(day, offset, -6.0);
        _rise = sun[0];
        _set = sun[1];
        _dawn = twilight[0];
        _dusk = twilight[1];
    }

    function draw(dc) {
        var clock = System.getClockTime();
        var hours = clock.hour + clock.min / 60.0;
        dc.setPenWidth(4);
        dc.setColor(NIGHT, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(208, 208, Rim.RADIUS);
        drawDay(dc);
        Rim.dot(dc, (hours - 12) * 15, 14, 8, hours >= _rise && hours < _set ? DOT_SUN : DOT_MOON);
    }

    // Het lichte deel, per graad de juiste kleur; gelijke kleuren in een keer
    private function drawDay(dc) {
        var start = Math.round((_dawn - 12) * 15).toNumber();
        var last = Math.round((_dusk - 12) * 15).toNumber();
        var color = toneAt(start);
        for (var i = start + 1; i <= last; i++) {
            var next = i < last ? toneAt(i) : -1;
            if (next != color) {
                // 1 graad overlap, zodat er geen naden in de ring zitten
                dc.setColor(color, Graphics.COLOR_TRANSPARENT);
                dc.drawArc(208, 208, Rim.RADIUS, Graphics.ARC_CLOCKWISE, Rim.compass(start), Rim.compass(i < last ? i + 1 : i));
                start = i;
                color = next;
            }
        }
    }

    private function toneAt(degrees) {
        var h = 12 + (degrees + 0.5) / 15;
        var morning = h < (_rise + _set) / 2;
        var into = morning ? h - _rise : _set - h;
        var dusk = morning ? _rise - _dawn : _dusk - _set;
        if (into < 0) {
            return mix(NIGHT, GLOW, 1 + into / dusk);
        } else if (into < 0.5) {
            return mix(GLOW, GOLD, into / 0.5);
        } else if (into < 1.3) {
            return mix(GOLD, DAY, (into - 0.5) / 0.8);
        }
        return DAY;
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

    // De plaats van het weerbericht of van de laatste gps-meting, anders de vorige
    private function readPlace() {
        var saved = Application.Storage.getValue("place");
        if (saved != null) {
            _lat = saved[0];
            _lon = saved[1];
        }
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
            return;
        }
        var degrees = place.toDegrees();
        var lat = degrees[0].toFloat();
        var lon = degrees[1].toFloat();
        // 0,0 en 180,180 betekenen dat het horloge zijn plaats niet kent
        if (lat.abs() > 89 || (lat.abs() < 0.01 && lon.abs() < 0.01)) {
            return;
        }
        _lat = lat;
        _lon = lon;
        Application.Storage.setValue("place", [lat, lon]);
    }

    // Tijdstippen waarop de zon de hoogte 'height' passeert, in uren na middernacht (lokale tijd)
    private function sunTimes(day, offset, height) {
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
        var midnight = 946728000 - day * 86400 + offset;
        return [((midnight + (noon - half) * 86400) / 3600).toFloat(), ((midnight + (noon + half) * 86400) / 3600).toFloat()];
    }
}
