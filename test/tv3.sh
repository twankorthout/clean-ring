#!/bin/bash
source test/kop2.sh
tv() { echo "$1" > /tmp/tv; }
flits() { xdotool mousemove $(at "$1" "$2") mousedown 1; sleep .02; xdotool mousemove $(at "$3" "$4"); sleep .02; xdotool mouseup 1; }
start '2027-01-01 20:00:00'
tv "on 12"
merk "drukke telefoon: meteen naar de tv en drie keer swipen"; app druk .1; tap 208 70; sleep .1; veeg 208 120 208 220; sleep .15; veeg 208 120 208 220; sleep .15; veeg 208 220 320 220; sleep 4; shot 01-druk
merk "drukke telefoon: volume, dan meteen swipen"; tap 346 208; sleep 1.45; veeg 208 120 208 220; sleep .1; veeg 208 120 208 220; sleep 4; shot 02-druk; said "druk"
tv "on 12"; app home; tap 208 70; sleep 1
merk "lang op harder: een keer"; xdotool mousemove $(at 346 208) mousedown 1; sleep 1.5; shot 03-lang; xdotool mouseup 1; sleep 3
merk "veegjes van 14, 26 en 40 punten"; veeg 208 200 208 214; sleep 1.2; veeg 208 200 208 226; sleep 1.2; veeg 208 200 208 240; sleep 1.5
merk "vier flitsen: omlaag, omhoog, links, rechts"; flits 208 160 208 260; sleep 1.5; flits 208 260 208 160; sleep 1.5; flits 260 208 150 208; sleep 1.5; flits 150 208 260 208; sleep 2; shot 04-flits
merk "flitsen vanaf een knop"; flits 139 328 139 240; sleep 1.5; flits 277 88 277 180; sleep 2; shot 05-flits
merk "iets scheef tikken op +: 6 punten"; flits 340 205 346 208; sleep 3
said "gebaren"
merk "traag: vasthouden met UP ertussen"; echo 3 > /tmp/traag; veeg 208 120 208 220; sleep .3; naar 208 120 208 220; sleep 1; xdotool mouseup 1; sleep .2; tap 346 208; sleep 9
merk "traag: vasthouden, twee keer harder, dan los"; naar 208 120 208 220; sleep .6; xdotool mouseup 1; sleep .1; naar 208 120 320 120; sleep .8; xdotool mouseup 1; sleep .1; naar 208 220 208 120; sleep .8; xdotool mouseup 1; sleep 10; echo .6 > /tmp/traag; said "traag"
merk "zonder telefoon"; ble 133; veeg 208 120 208 220; sleep 1; shot 10-zonder; tap 208 208; sleep 1; shot 11-nog-zonder; veeg 208 120 208 220; sleep 1; houd 208 120 208 220 1; sleep .5; tap 346 208; sleep .5; shot 12-zonder
ble 158; tap 208 208; sleep 2.5; shot 13-weer; veeg 208 120 208 220; sleep 1.5; shot 14-weer
merk "zonder telefoon tijdens vasthouden"; naar 208 120 208 220; sleep 1; shot 15-vast; xdotool mouseup 1; sleep 1; key back; sleep 1; shot 16-menu; said "zonder telefoon"
merk "stand nog onbekend: aan/uit, harder, omlaag"; echo 6 > /tmp/traagkijk; app home .1; tap 208 70; sleep .5; shot 20-onbekend; tap 139 88; sleep 1; shot 21-aanuit; tap 346 208; sleep .3; shot 22-harder; veeg 208 120 208 220; sleep 8; rm /tmp/traagkijk; shot 23-daarna
merk "tv niet bereikbaar"; tv unavailable; app home; shot 24-menu; tap 208 70; sleep 1; shot 25-onbereikbaar; veeg 208 120 208 220; sleep .5; tap 139 328; sleep 2; shot 26-youtube
merk "aan, maar volume onbekend"; tv on; app home; tap 208 70; sleep 1; tap 346 208; sleep .3; shot 27-harder; sleep 2; said "onbekend"
merk "melding over de app, daarna weer terug"; tv "on 12"; app home; tap 208 70; sleep 1; key back; sleep .7; shot 30-terug; tap 208 70; sleep .7; shot 31-weer-open; key back; sleep .5; key down; shot 32-verder; said "terug"
echo "== nagebootste Home Assistant"; cat /tmp/ha.log
