#!/bin/bash
source test/kop2.sh
swipe() { veeg 208 "$1" 208 "$2"; sleep .5; }
start '2027-01-01 23:00:00'
shot 01-23u-sleep; key start; shot 02-versturen; sleep 1; shot 03-versturen; sleep 1; shot 04-gelukt; sleep 3; shot 05-terug; app home; key back; sleep 1; shot 06-back; said "23:00"
start '2027-01-02 08:00:00'
shot 10-08u-leaving; key down; shot 11-omlaag-tv; key start; sleep .6; shot 12-tv; key back; sleep .6; key up; key up; shot 13-heating; key start; shot 14-verwarming
key up; key up; tap 158 320; tap 258 320; tap 258 320; shot 15-plus; swipe 250 120; shot 16-veeg; key back; shot 17-terug; key start; tap 208 170; sleep 1.6; shot 18-gezet; sleep 3; said "08:00"
start '2027-01-02 12:30:00'
shot 20-1230-tv-uit; key start; sleep .6; shot 21-uit; key back; sleep .5; tap 328 139; shot 22-thuis; tap 208 208; sleep 1.6; shot 23-welkom; sleep 3; app home; tap 328 277; tap 328 277; sleep 1.6; shot 24-lampen; sleep 3; said "12:30"
merk "drukke telefoon: meteen op START"; app druk .1; key down; key down; key start; sleep 3.5; shot 30-druk; sleep 2
merk "drukke telefoon: meteen naar de tv en swipen"; app druk .1; tap 208 70; sleep .1; veeg 208 120 208 220; sleep .2; veeg 208 120 208 220; sleep 3; shot 31-druk-tv; said "druk"
merk "lang op een knop: harder"; app home; tap 208 70; sleep .6; xdotool mousemove $(at 346 208) mousedown 1; sleep 1.5; shot 32-lang; xdotool mouseup 1; sleep 2
merk "heel kort veegje"; veeg 208 200 208 226; sleep 1.5; merk "twee toetsen door elkaar: vasthouden en UP"; naar 208 120 208 220; sleep .15; key up; sleep .8; shot 33-samen; xdotool mouseup 1; sleep 2; said "lang"
merk "zonder telefoon"; ble 133; veeg 208 120 208 220; sleep 1; shot 34-zonder; tap 208 208; sleep 1; shot 35-nog-zonder; veeg 208 120 208 220; sleep 1; shot 36-zonder; houd 208 120 208 220 1; sleep 1; ble 158; tap 208 208; sleep 2; shot 37-weer; veeg 208 120 208 220; sleep 1.5; shot 38-weer; said "zonder telefoon"
merk "na een tijd niets"; app kort; tap 208 70; sleep 8; shot 40-open; sleep 8; shot 41-dicht; said "kort"
echo "== niet ingesteld, tegel en wijzerplaat"
app leeg; shot 50-instellen; app echt; shot 51-tegel; tap 208 100; sleep 3; shot 52-uit-tegel; tap 208 70; sleep 1; shot 53-tv-uit-tegel
app face; shot 54-wijzerplaat; xdotool mousemove 323 465 mousedown 1; sleep 1.6; xdotool mouseup 1; sleep 3; shot 55-vasthouden 631x921+0+0; said "vasthouden"
echo "== fouten in het menu"
for m in 401 404 html; do echo $m > /tmp/mode; app home; shot "60-$m"; done; echo ok > /tmp/mode
echo "== nagebootste Home Assistant"; cat /tmp/ha.log
