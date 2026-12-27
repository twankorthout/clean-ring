import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.StringUtil;

// Dit kent Home Assistant van het horloge: een sensor met de stand in huis en een script voor de knoppen
const SENSOR = "sensor.horloge";
const SCRIPT = "script.horloge";

// Een vraag aan Home Assistant. De optie :context van makeWebRequest doet hetzelfde,
// maar laat de app vastlopen als er geen verbinding met de telefoon is.
class Question {

    private var _link;

    function initialize(link) {
        _link = link;
    }

    function onResponse(code, data) as Void {
        _link.onAnswer(self, code, data);
    }
}

// Praat met Home Assistant, via Garmin Connect op de telefoon
class HomeLink {

    private var _answer;
    private var _questions = [];
    private var _current = null;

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

    // Alleen het antwoord op de laatste vraag telt
    function onAnswer(question, code, data) {
        if (question == _current) {
            _current = null;
            _answer.invoke(code, data);
        }
    }

    // Wacht niet langer; een antwoord dat toch nog komt telt niet meer
    function forget() {
        _current = null;
    }

    private function send(path, data, kind) {
        _current = new Question(self);
        _questions.add(_current);
        Communications.makeWebRequest(address() + path, data, {
            :method => kind,
            :headers => {
                "Authorization" => "Bearer " + token(),
                "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON
            },
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, _current.method(:onResponse));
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
