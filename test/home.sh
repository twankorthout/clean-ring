#!/bin/bash
# Bedient de Home-app in Garmins simulator, tegen een nagebootste Home Assistant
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
echo ok > /tmp/mode
python3 test/ha.py > /tmp/ha.log 2>&1 &
sleep 1; echo "controle: $(curl -s -m 5 -o /dev/null -w '%{http_code}' https://ha.test/ 2>&1 || python3 -c "import urllib.request as u; print(u.urlopen('https://ha.test/').status)" 2>&1 | tail -1)"

build() { # naam, adres, token
  rm -rf /tmp/b; cp -r home-app /tmp/b
  [ "$1" = leeg ] && sed -i 's/9631d303/9631d304/' /tmp/b/manifest.xml  # eigen nummer, anders onthoudt de simulator de instellingen
  sed -i -e "s|<property id=\"address\" type=\"string\"></property>|<property id=\"address\" type=\"string\">$2</property>|" \
         -e "s|<property id=\"token\" type=\"string\"></property>|<property id=\"token\" type=\"string\">$3</property>|" /tmp/b/resources/settings/properties.xml
  # Zonder tegel start de simulator meteen in de app zelf
  [ -n "$4" ] || python3 -c "import re; p='/tmp/b/source/HomeApp.mc'; s=open(p, encoding='utf8').read(); n=re.sub(r'    function getGlanceView\(\) \{.*?\n    \}\n', '', s, flags=re.S); assert n != s; open(p, 'w', encoding='utf8').write(n)" || exit 1
  monkeyc -f /tmp/b/monkey.jungle -d fr265 -o "/tmp/$1.prg" -y /tmp/key.der -w || exit 1
}
echo "== bouwen"
build home "Https://HA.test/lovelace/0 " " Bearer TEST.token_1"
build leeg "" ""
build echt "ha.test" "TEST.token_1" tegel
monkeyc -f monkey.jungle -d fr265 -o /tmp/face.prg -y /tmp/key.der -w || exit 1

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
  for _ in 1 2 3; do
    pkill -f monkeydo; sleep .5; monkeydo "/tmp/$1.prg" fr265 > /tmp/app.log 2>&1 &
    if [ "$1" != home ]; then sleep "${2:-20}"; return; fi
    for _ in $(seq 1 50); do sleep .4; [ "$(asked)" -gt "$before" ] && break 2; done
    echo "nog eens starten"
  done
  sleep "${2:-1.7}"
}
field() { xdotool mousemove "$1" "$2" click --repeat 3 --delay 80 1; sleep .3; xdotool key ctrl+a; xdotool type "$3"; sleep .4; }
nl() { xdotool mousemove 73 12 click 1; sleep 1.2; xdotool mousemove 107 933 click 1; sleep 2; field 256 203 52.09; field 360 203 5.12; xdotool mousemove 1218 832 click 1; sleep 1.5; }
start() { pkill -f monkeydo; pkill -x simulator; sleep 2; faketime -f "@$1" simulator > /tmp/sim.log 2>&1 & sleep 7; app home; nl; app home; }
said() { echo "--- $1"; cat /tmp/app.log; }

start '2026-12-27 23:00:00'
shot 00-venster 631x921+0+0; shot 01-23u-sleep
key start; shot 02-versturen; sleep 1; shot 03-versturen; sleep 1; shot 04-gelukt; sleep 3; shot 05-terug; app home; key back; sleep 1; shot 06-back; said "23:00"

start '2026-12-27 08:00:00'
shot 10-08u-leaving; key down; shot 11-omlaag; key up; key up; shot 12-heating; key start; shot 13-verwarming
key up; key up; shot 14-warmer; tap 158 320; shot 15-min; tap 258 320; tap 258 320; shot 16-plus; swipe 250 120; shot 17-veeg
key back; shot 18-terug; key start; tap 208 170; sleep 1.6; shot 19-gezet; sleep 3; said "08:00"

start '2026-12-27 19:30:00'
shot 20-1930-lights; tap 208 346; shot 21-kies-sleep; swipe 120 280; shot 22-veeg; tap 328 277; tap 328 277; sleep 1.4; shot 23-lampen; sleep 3
app home; tap 208 70; tap 208 208; sleep 1.4; shot 24-stofzuiger; sleep 3; app home; tap 208 70; shot 25-bezig; tap 328 139; shot 26-thuis; tap 208 208; sleep 1.4; shot 27-welkom; sleep 3; said "19:30"

echo "== fouten"
for m in 401 404 404html html 500; do echo $m > /tmp/mode; app home; shot "30-$m"; done
echo ok > /tmp/mode; app home; echo 400 > /tmp/mode; key start; sleep 2; shot 31-400; echo ok > /tmp/mode; tap 208 208; sleep 2; shot 32-opnieuw
echo 500 > /tmp/mode; key start; sleep 2; shot 33-500; tap 208 208; sleep 2; shot 33b-terug
echo hang > /tmp/mode; app home 3; shot 34-wachten; key start; sleep 21.5; shot 35-stil; echo ok > /tmp/mode; tap 208 208; sleep 3; shot 35b-hersteld
app leeg; shot 36-instellen
app home; sleep 32; shot 37-na-30s; said "fouten"

echo "== wijzerplaat"
app echt; shot 38-tegel; tap 208 100; sleep 3; shot 39-uit-tegel
app face; shot 40-wijzerplaat; xdotool mousemove 323 465 mousedown 1; sleep 1.6; xdotool mouseup 1; sleep 3; shot 41-vasthouden 631x921+0+0; said "vasthouden"
xdotool mousemove 73 12 click 1; sleep 2; shot 90-menu 1280x1024+0+0
echo "== nagebootste Home Assistant"; cat /tmp/ha.log
echo "== simulator"; tail -30 /tmp/sim.log
