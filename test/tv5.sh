#!/bin/bash
source test/kop2.sh
start '2027-01-01 20:00:00'
tv "on 12"; open home
merk "drie gewone swipes vlak na elkaar: omlaag, omlaag, omhoog"; veeg 208 120 208 220; sleep .1; veeg 208 120 208 220; sleep .1; veeg 208 220 208 120; sleep 3
merk "zes flitsen naar rechts, elk 1,5 s"; for i in 1 2 3 4 5 6; do flits 150 208 260 208; sleep 1.5; done
merk "vier flitsen naar rechts, elk 0,45 s"; for i in 1 2 3 4; do flits 150 208 260 208; sleep .45; done; sleep 2.5
merk "swipe omlaag, 0,4 s later een flits omhoog, en andersom"; veeg 208 120 208 220; sleep .4; flits 208 260 208 160; sleep 2; flits 208 260 208 160; sleep .4; veeg 208 120 208 220; sleep 2.5; shot 01-open
merk "vijf keer 1 s vasthouden: omlaag, omhoog, links, rechts, omlaag"
houd 208 120 208 220 1; sleep 1; houd 208 260 208 160 1; sleep 1; houd 260 208 150 208 1; sleep 1; houd 150 208 260 208 1 02-rechts-vast; sleep 1; houd 208 120 208 220 1 03-omlaag-vast; sleep 1; said "gebaren"
open home; merk "zonder telefoon, twee keer opnieuw"; ble 133; veeg 208 120 208 220; sleep 1; shot 10-zonder; tap 208 208; sleep 1; shot 11-nog-zonder; veeg 208 120 208 220; sleep .5; tap 208 208; sleep 1; shot 12-nog-zonder
ble 158; tap 208 208; sleep 2.5; shot 13-weer; veeg 208 120 208 220; sleep 1.5; shot 14-weer; said "zonder telefoon"
echo 500 > /tmp/mode; merk "storing 500: swipe, opnieuw, dan weer goed"; veeg 208 120 208 220; sleep 2; shot 15-storing; tap 208 208; sleep 2; shot 16-nog-storing; echo ok > /tmp/mode; tap 208 208; sleep 2.5; shot 17-goed; veeg 208 120 208 220; sleep 1.5; said "storing"
tv off; merk "tv uit: swipe telt niet, tik in het midden zet hem aan, dan swipe"; open home; veeg 208 120 208 220; sleep 1; shot 20-uit; tap 208 208; sleep .3; shot 21-aan; sleep 1; veeg 208 120 208 220; sleep 6; shot 22-aan; said "uit"
tv "on 12"; open terug; merk "horloge sluit zelf na rechts: swipe, flits, flits, omlaag"; veeg 150 208 260 208; sleep 2; flits 150 208 260 208; sleep 2; flits 150 208 260 208; sleep 2; shot 30-terug; veeg 208 120 208 220; sleep 1.5; key back; sleep .7; shot 32-menu; said "terug"
tv "on 12"; open doof; merk "horloge meldt geen knoppen: flits rechts, BACK, BACK"; flits 150 208 260 208; sleep 2.5; key back; sleep .3; shot 41-nog-open; key back; sleep .8; shot 42-menu; said "doof"
tv "on 12"; echo 3 > /tmp/traagkijk; open druk .7 .1; merk "drukke telefoon: omlaag, omlaag, rechts"; veeg 208 120 208 220; sleep .15; veeg 208 120 208 220; sleep .15; veeg 208 220 320 220; sleep 5; shot 50-druk; rm /tmp/traagkijk; said "druk"
echo "== nagebootste Home Assistant"; cat /tmp/ha.log
