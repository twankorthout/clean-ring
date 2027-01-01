#!/bin/bash
source test/kop2.sh
start '2027-01-01 20:00:00'
tv "on 12"; open home
merk "zes flitsen naar rechts, elk 1,5 s"; for i in 1 2 3 4 5 6; do flits 150 208 260 208; sleep 1.5; done
merk "drie flitsen naar rechts, elk 0,45 s"; for i in 1 2 3; do flits 150 208 260 208; sleep .45; done; sleep 2.5
merk "swipe omlaag, 0,4 s later een flits omhoog, en andersom"; veeg 208 120 208 220; sleep .4; flits 208 260 208 160; sleep 2; flits 208 260 208 160; sleep .4; veeg 208 120 208 220; sleep 2.5; shot 01-open
merk "vijf keer 1 s vasthouden: omlaag, omhoog, links, rechts, omlaag"
houd 208 120 208 220 1; sleep 1; houd 208 260 208 160 1; sleep 1; houd 260 208 150 208 1; sleep 1; houd 150 208 260 208 1 02-rechts-vast; sleep 1; houd 208 120 208 220 1 03-omlaag-vast; sleep 1
merk "drie keer 1 s vasthouden na een snelle beweging"; for i in 1 2 3; do xdotool mousemove $(at 208 120) mousedown 1; sleep .03; xdotool mousemove $(at 208 170); sleep .03; xdotool mousemove $(at 208 225); sleep 1; xdotool mouseup 1; sleep 1.3; done
merk "BACK"; key back; sleep .8; shot 04-menu; said "gebaren"
tv "on 12"; open home; merk "na BACK ooit: vijf flitsen naar rechts, elk 0,45 s"; for i in 1 2 3 4 5; do flits 150 208 260 208; sleep .45; done; sleep 2; shot 05-open; key back; sleep .8; shot 06-menu; said "flitsen"
tv "on 12"; open doof; merk "horloge meldt geen knoppen: flits rechts, dan vier keer BACK"; flits 150 208 260 208; sleep 2; key back; key back; sleep .2; shot 10-nog-open; key back; key back; sleep .8; shot 11-menu; said "doof"
tv "on 12"; open terug; merk "horloge sluit zelf na rechts: swipe, flits, flits vlak erna, omlaag"; veeg 150 208 260 208; sleep 2; flits 150 208 260 208; sleep .6; flits 150 208 260 208; sleep 2; shot 20-open; veeg 208 120 208 220; sleep 1.5; key back; sleep .8; shot 21-menu; said "terug"
echo "== nagebootste Home Assistant"; cat /tmp/ha.log
