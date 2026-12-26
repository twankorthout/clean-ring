#!/bin/bash
export DEBIAN_FRONTEND=noninteractive
(apt-get update && apt-get install -y imagemagick xdotool x11-utils tzdata faketime) > /tmp/apt.log 2>&1 || tail -20 /tmp/apt.log
ln -sf /usr/share/zoneinfo/Europe/Amsterdam /etc/localtime
openssl genrsa 4096 2>/dev/null | openssl pkcs8 -topk8 -nocrypt -outform DER -out /tmp/key.der
monkeyc -f monkey.jungle -d fr265 -o /tmp/app.prg -y /tmp/key.der -w || exit 1
mkdir -p /root/.Garmin/ConnectIQ; echo 'TimeSetting=1' >> /root/.Garmin/ConnectIQ/simulator.ini

export DISPLAY=:1 DONT_FAKE_MONOTONIC=1 FAKETIME_DONT_FAKE_MONOTONIC=1
Xvfb :1 -screen 0 1280x1024x24 > /dev/null 2>&1 &
sleep 2
shot() { import -window root "/tmp/s.png"; convert /tmp/s.png -crop "${2:-631x921+0+0}" +repage "out/$1.png"; }
settings() { xdotool mousemove 73 12 click 1; sleep 1.2; }
app() { pkill -f monkeydo; sleep .5; monkeydo /tmp/app.prg fr265 > /tmp/app.log 2>&1 & sleep "$1"; }
mode() { settings; xdotool mousemove 112 959; sleep 1; xdotool mousemove 330 959; sleep .4; xdotool mousemove 350 "$1" click 1; sleep 2.5; }
field() { xdotool mousemove "$1" "$2" click --repeat 3 --delay 80 1; sleep .3; xdotool key ctrl+a; xdotool type "$3"; sleep .4; }
nl() { settings; xdotool mousemove 107 933 click 1; sleep 2; field 256 203 52.09; field 360 203 5.12; xdotool mousemove 1218 832 click 1; sleep 1.5; }
start() {
  pkill -f monkeydo; pkill -x simulator; sleep 2
  faketime -f "@$1" simulator > /tmp/sim.log 2>&1 &
  sleep 7; app 13; nl; app 9
}

n=1
for t in '2026-12-26 13:24:00' '2026-12-26 07:12:00' '2026-12-26 22:41:00' '2026-06-21 13:24:00'; do
  start "$t"
  k="$(printf '%02d' $n)-$(echo "$t" | cut -c6-16 | tr ' :' '--')"
  shot "$k-active"
  mode 984; shot "$k-aod"
  echo "--- $t"; cat /tmp/app.log
  n=$((n+1))
done
xdotool mousemove 20 12 click 1; sleep 1; xdotool mousemove 104 237 click 1; sleep 3; shot 90-heatmap 1280x1024+0+0
for w in $(xdotool search --onlyvisible --name '' 2>/dev/null); do echo "heatmap: $w $(xdotool getwindowname "$w") $(xdotool getwindowgeometry "$w" | tr '\n' ' ')"; done
xdotool key Escape; sleep .5; xdotool key alt+F4; sleep 1
mode 959
xdotool mousemove 150 12 click 1; sleep 1; xdotool mousemove 198 87; sleep 1.2; shot 91-monitoring 1280x1024+0+0
xdotool key Escape; sleep .3; xdotool key Escape; sleep .3; xdotool key Escape; sleep .5
settings; xdotool mousemove 126 708 click 1; sleep 2; shot 92-battery 1280x1024+0+0
