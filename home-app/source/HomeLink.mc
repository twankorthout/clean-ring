import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.StringUtil;

// Dit kent Home Assistant van het horloge: een sensor met de stand in huis en een script voor de knoppen
const SENSOR = "sensor.horloge";
const SCRIPT = "script.horloge";

// Praat met Home Assistant, via Garmin Connect op de telefoon
class HomeLink {

    private var _answer;
    private var _turn = 0;
    private var _busy = false;

    // answer krijgt (code, data) van elk antwoord
    function initialize(answer) {
        _answer = answer;
    }

    // Staan het adres en het token in de instellingen?
    function isSet() {
        return address() != null && token() != null;
    }

    // Vraagt de stand in huis
    function look() {
        send("/api/states/" + SENSOR, null, Communications.HTTP_REQUEST_METHOD_GET);
    }

    // Geeft door welke knop is ingedrukt
    function press(button, temperature) {
        var data = {"button" => button};
        if (temperature != null) {
            data["temperature"] = temperature;
        }
        send("/api/services/script/horloge", data, Communications.HTTP_REQUEST_METHOD_POST);
    }

    // Vergeet de lopende vraag; een antwoord dat toch nog komt telt niet meer
    function stop() {
        _turn += 1;
        if (_busy) {
            _busy = false;
            Communications.cancelAllRequests();
        }
    }

    function onAnswer(code, data, turn) {
        if (turn == _turn) {
            _busy = false;
            _answer.invoke(code, data);
        }
    }

    private function send(path, data, kind) {
        stop();
        _busy = true;
        Communications.makeWebRequest(address() + path, data, {
            :method => kind,
            :headers => {
                "Authorization" => "Bearer " + token(),
                "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON
            },
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
            :context => _turn
        }, method(:onAnswer));
    }

    // Alleen het adres zelf, met https ervoor en zonder wat er na de schuine streep komt
    private function address() {
        var text = setting("address").toLower();
        if (text.equals("")) {
            return null;
        }
        var start = text.find("://");
        if (start == null) {
            text = "https://" + text;
            start = 5;
        }
        var host = text.substring(start + 3, text.length());
        var end = host.find("/");
        if (end != null) {
            host = host.substring(0, end);
        }
        return host.equals("") ? null : text.substring(0, start + 3) + host;
    }

    private function token() {
        var text = setting("token");
        if (text.find("Bearer") == 0) {
            text = text.substring(6, text.length());
        }
        return text.equals("") ? null : text;
    }

    // Een instelling zonder spaties en regeleinden die bij het plakken zijn meegekomen
    private function setting(name) {
        var value = Application.Properties.getValue(name);
        if (!(value instanceof Lang.String)) {
            return "";
        }
        var letters = value.toCharArray();
        var kept = [];
        for (var i = 0; i < letters.size(); i++) {
            if (letters[i].toNumber() > 32) {
                kept.add(letters[i]);
            }
        }
        return kept.size() == 0 ? "" : StringUtil.charArrayToString(kept);
    }
}
