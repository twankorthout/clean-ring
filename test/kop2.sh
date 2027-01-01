#!/bin/bash
# Bedient de afstandsbediening van de Home-app in Garmins simulator, tegen een nagebootste Home Assistant
export DEBIAN_FRONTEND=noninteractive
(apt-get update && apt-get install -y imagemagick xdotool x11-utils tzdata faketime python3 ca-certificates openssl) > /tmp/apt.log 2>&1 || tail -20 /tmp/apt.log
ln -sf /usr/share/zoneinfo/Europe/Amsterdam /etc/localtime
openssl genrsa 4096 2>/dev/null | openssl pkcs8 -topk8 -nocrypt -outform DER -out /tmp/key.der

(cd /tmp; export FAKETIME='2026-12-20 12:00:00'; ssl() { faketime "$FAKETIME" openssl "$@"; }
 ssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.crt -days 30 -subj "/CN=Test CA" -addext "basicConstraints=critical,CA:TRUE"
 ssl req -newkey rsa:2048 -nodes -keyout ha.key -out ha.csr -subj "/CN=ha.test"
 echo "subjectAltName=DNS:ha.test" > san.txt
 ssl x509 -req -in ha.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 30 -out ha.crt -extfile san.txt
 cp ca.crt /usr/local/share/ca-certificates/test-ca.crt; update-ca-certificates) > /tmp/cert.log 2>&1 || tail /tmp/cert.log
echo "127.0.0.1 ha.test" >> /etc/hosts
echo ok > /tmp/mode; echo .6 > /tmp/traag
: > /tmp/ha.log; python3 test/ha.py >> /tmp/ha.log 2>&1 &
sleep 1; echo "controle: $(curl -s -m 5 -o /dev/null -w '%{http_code}' https://ha.test/ 2>&1 || python3 -c "import urllib.request as u; print(u.urlopen('https://ha.test/').status)" 2>&1 | tail -1)"

build() { # naam, adres, token
  rm -rf /tmp/b; cp -r home-app /tmp/b
  [ "$1" = leeg ] && sed -i 's/9631d303/9631d304/' /tmp/b/manifest.xml  # eigen nummer, anders onthoudt de simulator de instellingen
  sed -i -e "s|<property id=\"address\" type=\"string\"></property>|<property id=\"address\" type=\"string\">$2</property>|" \
         -e "s|<property id=\"token\" type=\"string\"></property>|<property id=\"token\" type=\"string\">$3</property>|" /tmp/b/resources/settings/properties.xml
  python3 test/variant.py "$1" || exit 1
  # Zonder tegel start de simulator meteen in de app zelf
  [ -n "$4" ] || python3 -c "import re; p='/tmp/b/source/HomeApp.mc'; s=open(p, encoding='utf8').read(); n=re.sub(r'    function getGlanceView\(\) \{.*?\n    \}\n', '', s, flags=re.S); assert n != s; open(p, 'w', encoding='utf8').write(n)" || exit 1
  monkeyc -f /tmp/b/monkey.jungle -d fr265 -o "/tmp/$1.prg" -y /tmp/key.der -w || exit 1
}
echo "== bouwen"
for v in $VARIANTEN; do
  case $v in
    leeg) build leeg "" "";;
    echt) build echt "ha.test" "TEST.token_1" tegel;;
    face) monkeyc -f monkey.jungle -d fr265 -o /tmp/face.prg -y /tmp/key.der -w || exit 1;;
    *) build "$v" "ha.test" "TEST.token_1";;
  esac
done

mkdir -p /root/.Garmin/ConnectIQ; echo 'TimeSetting=1' >> /root/.Garmin/ConnectIQ/simulator.ini
export DISPLAY=:1 DONT_FAKE_MONOTONIC=1 FAKETIME_DONT_FAKE_MONOTONIC=1
Xvfb :1 -screen 0 1280x1024x24 > /dev/null 2>&1 &
sleep 2
fouten() { grep -A12 -i "error\|exception" /tmp/app.log && : > /tmp/app.log; }
shot() { fouten; import -window root /tmp/s.png; convert /tmp/s.png -crop "${2:-436x436+105+247}" +repage "out/$1.png"; }
at() { echo $((115 + $1)) $((257 + $2)); }
tap() { xdotool mousemove $(at "$1" "$2") mousedown 1; sleep .08; xdotool mouseup 1; sleep .5; }
key() { case $1 in start) p="559 328";; back) p="568 608";; up) p="37 461";; down) p="76 608";; esac; xdotool mousemove $p mousedown 1; sleep .12; xdotool mouseup 1; sleep .5; }
swipe() { xdotool mousemove $(at 208 "$1") mousedown 1; for i in 1 2 3 4 5 6; do sleep .02; xdotool mousemove $(at 208 $(($1 + ($2 - $1) * i / 6))); done; xdotool mouseup 1; sleep .5; }
asked() { grep -c "GET /api" /tmp/ha.log; }
# Start een app; bij home wachten tot hij de stand in huis heeft gevraagd, en zo nodig nog eens starten
app() {
  local before; before=$(asked)
  if [ "$1" = leeg ] || [ "$1" = echt ] || [ "$1" = face ]; then pkill -f monkeydo; sleep .5; monkeydo "/tmp/$1.prg" fr265 >> /tmp/app.log 2>&1 & sleep "${2:-20}"; return; fi
  for _ in 1 2 3; do
    pkill -f monkeydo; sleep .5; monkeydo "/tmp/$1.prg" fr265 >> /tmp/app.log 2>&1 &
    
    for _ in $(seq 1 50); do sleep .4; [ "$(asked)" -gt "$before" ] && break 2; done
    echo "nog eens starten"
  done
  sleep "${2:-1.7}"
}
field() { xdotool mousemove "$1" "$2" click --repeat 3 --delay 80 1; sleep .3; xdotool key ctrl+a; xdotool type "$3"; sleep .4; }
nl() { xdotool mousemove 73 12 click 1; sleep 1.2; xdotool mousemove 107 933 click 1; sleep 2; field 256 203 52.09; field 360 203 5.12; xdotool mousemove 1218 832 click 1; sleep 1.5; }
start() { pkill -f monkeydo; pkill -x simulator; sleep 2; faketime -f "@$1" simulator > /tmp/sim.log 2>&1 & sleep 7; app home; nl; app home; }
said() { echo "--- $1"; cat /tmp/app.log; : > /tmp/app.log; }


sleep_() { sleep "$1"; }
naar() { xdotool mousemove $(at "$1" "$2") mousedown 1; for i in 1 2 3 4 5 6; do sleep .015; xdotool mousemove $(at $(($1 + ($3 - $1) * i / 6)) $(($2 + ($4 - $2) * i / 6))); done; }
veeg() { naar "$@"; xdotool mouseup 1; }
houd() { naar "$1" "$2" "$3" "$4"; sleep "$5"; [ -n "$6" ] && shot "$6"; xdotool mouseup 1; sleep .6; }
merk() { echo "## $1" | tee -a /tmp/ha.log >> /tmp/app.log; }
ble() { xdotool mousemove 73 12 click 1; sleep 1.2; xdotool mousemove 121 108; sleep 1; xdotool mousemove 330 108; sleep .5; xdotool mousemove 400 108; sleep 1; xdotool mousemove 640 108; sleep .5; xdotool mousemove 690 "$1" click 1; sleep 2; }
tv() { echo "$1" > /tmp/tv; }
# Start de app en opent de afstandsbediening; de eerste 0,6 seconde telt een tik nog niet
open() { app "$1" "${2:-1.7}"; tap 208 70; sleep "${3:-1}"; }
flits() { xdotool mousemove $(at "$1" "$2") mousedown 1; sleep .02; xdotool mousemove $(at "$3" "$4"); sleep .02; xdotool mouseup 1; }
