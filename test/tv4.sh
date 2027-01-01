#!/bin/bash
source test/kop2.sh
start '2027-01-01 20:00:00'
tv "on 12"; echo 3 > /tmp/traagkijk
merk "drukke telefoon: meteen naar de tv en swipen: omlaag, omlaag, rechts"; open druk .7 .1; veeg 208 120 208 220; sleep .15; veeg 208 120 208 220; sleep .15; veeg 208 220 320 220; sleep 5; shot 01-druk
merk "drukke telefoon: volume, dan meteen twee keer omlaag"; tap 346 208; sleep 1.45; veeg 208 120 208 220; sleep .1; veeg 208 120 208 220; sleep 5; shot 02-druk; said "druk"; rm /tmp/traagkijk
tv "on 12"; open home
merk "vijf flitsen: omlaag, omhoog, links, rechts, rechts"; flits 208 160 208 260; sleep 1.5; flits 208 260 208 160; sleep 1.5; flits 260 208 150 208; sleep 1.5; flits 150 208 260 208; sleep 1.5; flits 150 208 260 208; sleep 1.5; shot 04-flits
merk "flitsen vanaf YouTube en BACK"; flits 139 328 139 240; sleep 1.5; flits 277 88 277 180; sleep 1.5
merk "scheef tikken op +: 6 punten"; flits 340 205 346 208; sleep 3
merk "twee keer rechts kort na elkaar"; flits 150 208 260 208; sleep .3; flits 150 208 260 208; sleep 2; shot 05-open
merk "knop BACK: terug naar het menu"; key back; sleep 1; shot 06-menu
open home; merk "na BACK ooit: rechts"; flits 150 208 260 208; sleep 1.5; veeg 150 208 260 208; sleep 1.5; shot 07-open; said "gebaren"
open home; merk "traag: omlaag, dan vasthouden met + ertussen"; echo 3 > /tmp/traag; veeg 208 120 208 220; sleep .3; naar 208 120 208 220; sleep 1; xdotool mouseup 1; sleep .2; tap 346 208; sleep 8
merk "traag: omlaag, rechts vast, omhoog vast, elk 0,8 s"; veeg 208 120 208 220; sleep .2; naar 208 120 320 120; sleep .9; xdotool mouseup 1; sleep .1; naar 208 220 208 120; sleep .9; xdotool mouseup 1; sleep 9; echo .6 > /tmp/traag
merk "vasthouden en UP tegelijk"; naar 208 120 208 220; sleep .8; xdotool mousemove 37 461; sleep .3; xdotool mouseup 1; sleep 2; said "traag"
open home; merk "zonder telefoon"; ble 133; veeg 208 120 208 220; sleep 1; shot 10-zonder; tap 208 208; sleep 1; shot 11-nog-zonder; houd 208 120 208 220 1; sleep .5; shot 12-zonder
ble 158; tap 208 208; sleep 2.5; shot 13-weer; veeg 208 120 208 220; sleep 1.5; shot 14-weer; said "zonder telefoon"
tv "on 12"; echo 7 > /tmp/traagkijk; merk "stand nog onbekend: aan/uit, +, omlaag"; open home .8 .6; shot 20-onbekend; tap 139 88; shot 21-aanuit; sleep .6; tap 346 208; shot 22-harder; veeg 208 120 208 220; sleep 9; rm /tmp/traagkijk; sleep 8; shot 23-daarna; said "onbekend"
tv unavailable; merk "tv niet bereikbaar"; app home; key up; key up; key up; key up; shot 24-menu; tap 208 70; sleep 1; shot 25-onbereikbaar; veeg 208 120 208 220; sleep .5; tap 277 328; sleep .3; shot 26-vod; sleep 7; shot 27-daarna
tv "on 12"; open terug; merk "horloge sluit zelf na rechts: veeg en flits"; veeg 150 208 260 208; sleep 2; shot 30-terug; flits 150 208 260 208; sleep 2; shot 31-terug; veeg 208 120 208 220; sleep 1.5; key back; sleep .7; shot 32-menu; said "terug"
tv "on 12"; open doof; merk "horloge meldt geen knoppen: rechts, rechts, BACK, BACK"; flits 150 208 260 208; sleep 2.5; veeg 150 208 260 208; sleep .3; veeg 150 208 260 208; sleep 2.5; shot 40-open; key back; sleep .3; shot 41-nog-open; key back; sleep .8; shot 42-menu; said "doof"
echo "== nagebootste Home Assistant"; cat /tmp/ha.log
