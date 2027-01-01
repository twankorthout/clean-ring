import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.StringUtil;

// Dit kent Home Assistant van het horloge: een sensor met de stand in huis en een script voor de knoppen
const SENSOR = "sensor.horloge";
const SCRIPT = "script.horloge";

// Waar een antwoord bij hoort: kijken hoe het huis erbij staat, een knop, of toetsen voor de tv
const LOOKED = 0;
const PRESSED = 1;
const TYPED = 2;

// Een vraag aan Home Assistant. De optie :context van makeWebRequest doet hetzelfde,
// maar laat de app vastlopen als er geen verbinding met de telefoon is.
class Question {

    var about;
    var path;
    var data;

    private var _link;

    function initialize(link, ofKind, toPath, withData) {
        _link = link;
        about = ofKind;
        path = toPath;
        data = withData;
    }

    function onResponse(code, answer) as Void {
        _link.onAnswer(self, code, answer);
    }
}

// Praat met Home Assistant, via Garmin Connect op de telefoon
class HomeLink {

    // Krijgt (soort vraag, code, antwoord) te horen; het scherm dat open is zet zich hier neer
    var answer = null;

    private var _asked = [];
    private var _current = null;
    private var _again = null;

    // Toetsen voor de tv die nog weg moeten, als [naam, aantal], en het bericht dat onderweg is
    private var _keys = [];
    private var _typing = null;

    // Staan het adres en het token in de instellingen?
    function isSet() {
        return address() != null && token() != null;
    }

    // Vraagt de stand in huis
    function look() {
        _current = new Question(self, LOOKED, "/api/states/" + SENSOR, null);
        ask(_current);
    }

    function isLooking() {
        return _current != null;
    }

    // Geeft door welke knop is ingedrukt, met wat daarbij hoort
    function press(button, data) {
        data["button"] = button;
        _current = new Question(self, PRESSED, "/api/services/script/horloge", data);
        ask(_current);
    }

    // Wacht niet langer; een antwoord dat toch nog komt telt niet meer
    function forget() {
        _current = null;
    }

    // Een toets van de tv. Wat je drukt terwijl er al een bericht onderweg is, gaat samen in het volgende.
    // Zo blijft de volgorde kloppen, ook als de telefoon traag is
    function type(key) {
        var last = _keys.size() == 0 ? null : _keys[_keys.size() - 1];
        if (last != null && last[0].equals(key)) {
            last[1] += 1;
        } else {
            _keys.add([key, 1]);
        }
        sendKeys();
    }

    // Laat een ingedrukte toets los. Was het indrukken nog niet verstuurd, dan wordt het een rij klikken
    function release(key, clicks) {
        var last = _keys.size() == 0 ? null : _keys[_keys.size() - 1];
        if (last != null && last[0].equals(key + "+")) {
            _keys[_keys.size() - 1] = [key, clicks];
        } else {
            type(key + "-");
        }
    }

    function isTyping() {
        return _typing != null;
    }

    function stopTyping() {
        _typing = null;
        _keys = [];
    }

    // Van kijken en drukken telt alleen het antwoord op de laatste vraag
    function onAnswer(question, code, data) {
        _asked.remove(question);
        var counts = question == _current || question == _typing;
        // Sommige telefoons doen er maar een tegelijk; dan gaat deze zodra de vorige klaar is
        if (counts && code == Communications.BLE_QUEUE_FULL && _asked.size() > 0) {
            _again = question;
            return;
        }
        if (question == _current) {
            _current = null;
            answer.invoke(question.about, code, data);
        } else if (question == _typing) {
            _typing = null;
            if (isDone(code)) {
                sendKeys();
            } else {
                _keys = [];
            }
            answer.invoke(TYPED, code, data);
        }
        if (_again != null) {
            question = _again;
            _again = null;
            if (question == _current || question == _typing) {
                ask(question);
            }
        }
    }

    // Bij een te lang antwoord heeft Home Assistant het wel gedaan
    function isDone(code) {
        return code == 200 || code == Communications.NETWORK_RESPONSE_TOO_LARGE || code == Communications.NETWORK_RESPONSE_OUT_OF_MEMORY;
    }

    private function sendKeys() {
        if (_typing != null || _keys.size() == 0) {
            return;
        }
        var keys = "";
        for (var i = 0; i < _keys.size(); i++) {
            keys += (i == 0 ? "" : ",") + _keys[i][0] + (_keys[i][1] > 1 ? "*" + _keys[i][1] : "");
        }
        _keys = [];
        _typing = new Question(self, TYPED, "/api/services/script/horloge", {"button" => "tv", "keys" => keys});
        ask(_typing);
    }

    // Zonder telefoon komt het antwoord al voordat deze regel klaar is
    private function ask(question) {
        _asked.add(question);
        Communications.makeWebRequest(address() + question.path, question.data, {
            :method => question.about == LOOKED ? Communications.HTTP_REQUEST_METHOD_GET : Communications.HTTP_REQUEST_METHOD_POST,
            :headers => {
                "Authorization" => "Bearer " + token(),
                "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON
            },
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, question.method(:onResponse));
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
