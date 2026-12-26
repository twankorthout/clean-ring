#!/bin/bash
export DEBIAN_FRONTEND=noninteractive
(apt-get update && apt-get install -y imagemagick xdotool x11-utils tzdata faketime) > /tmp/apt.log 2>&1 || tail -20 /tmp/apt.log
ln -sf /usr/share/zoneinfo/Europe/Amsterdam /etc/localtime
date
openssl genrsa 4096 2>/dev/null | openssl pkcs8 -topk8 -nocrypt -outform DER -out /tmp/key.der
monkeyc -f monkey.jungle -d fr265 -o /tmp/app.prg -y /tmp/key.der -w || exit 1
ls -l /tmp/app.prg

export DISPLAY=:1
Xvfb :1 -screen 0 1280x1024x24 > /dev/null 2>&1 &
sleep 2
simulator > /tmp/sim.log 2>&1 &
sleep 8
monkeydo /tmp/app.prg fr265 > /tmp/app.log 2>&1 &
sleep 12
shot() { import -window root "out/$1.png"; }
shot 01-active
echo "--- windows"
for w in $(xdotool search --onlyvisible --name '' 2>/dev/null); do echo "$w $(xdotool getwindowname "$w") $(xdotool getwindowgeometry "$w" | tr '\n' ' ')"; done
echo "--- app output"; cat /tmp/app.log
echo "--- sim output"; tail -20 /tmp/sim.log

# Menu's bekijken
i=2
for x in 20 70 130 190 250 310; do
  xdotool mousemove "$x" 12 click 1; sleep 1.2
  shot "$(printf '%02d' $i)-menu-$x"; i=$((i+1))
  xdotool key Escape; sleep 0.4; xdotool key Escape; sleep 0.4
done
echo "--- app output after"; cat /tmp/app.log
