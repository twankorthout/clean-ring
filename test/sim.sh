#!/bin/bash
export DEBIAN_FRONTEND=noninteractive
(apt-get update && apt-get install -y imagemagick xdotool x11-utils tzdata faketime) > /tmp/apt.log 2>&1 || tail -20 /tmp/apt.log
ln -sf /usr/share/zoneinfo/Europe/Amsterdam /etc/localtime
openssl genrsa 4096 2>/dev/null | openssl pkcs8 -topk8 -nocrypt -outform DER -out /tmp/key.der
monkeyc -f monkey.jungle -d fr265 -o /tmp/app.prg -y /tmp/key.der -w || exit 1

export DISPLAY=:1
Xvfb :1 -screen 0 1280x1024x24 > /dev/null 2>&1 &
sleep 2
simulator > /tmp/sim.log 2>&1 &
sleep 8
monkeydo /tmp/app.prg fr265 > /tmp/app.log 2>&1 &
sleep 10
shot() { import -window root "out/$1.png"; }
settings() { xdotool mousemove 73 12 click 1; sleep 1.2; }
windows() { for w in $(xdotool search --onlyvisible --name '' 2>/dev/null); do echo "$1: $w $(xdotool getwindowname "$w") $(xdotool getwindowgeometry "$w" | tr '\n' ' ')"; done; }

settings; xdotool mousemove 110 33; sleep 1.5; shot 01-time-display
xdotool mousemove 330 33; sleep .5; xdotool mousemove 350 58 click 1; sleep 2; shot 02-after-time-display
settings; xdotool mousemove 112 959; sleep 1.5; shot 03-display-mode
xdotool mousemove 330 959; sleep .5; xdotool mousemove 350 984 click 1; sleep 3; shot 04-after-display-mode
xdotool key Escape; sleep .3; xdotool key Escape; sleep .5
settings; xdotool mousemove 106 908 click 1; sleep 2; shot 05-position; windows position
xdotool key Escape; sleep 1
settings; xdotool mousemove 107 933 click 1; sleep 2; shot 06-weather; windows weather
xdotool key Escape; sleep 1
shot 07-end
echo "--- app output"; cat /tmp/app.log
find /root/.Garmin /root/.config /tmp -maxdepth 4 -newer /tmp/key.der -type f 2>/dev/null | grep -v -E "Devices|Fonts" | head -40
