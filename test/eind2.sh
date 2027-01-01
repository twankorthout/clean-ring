#!/bin/bash
VARIANTEN="home druk kort leeg echt face"; source test/kop2.sh
start '2027-01-01 23:00:00'
merk "23:00"; shot 01-23u-sleep; key start; shot 02-versturen; sleep 2; shot 04-gelukt; sleep 3; shot 05-terug; app home; key back; sleep 1; shot 06-back; said "23:00"
start '2027-01-02 08:00:00'
merk "08:00"; shot 10-08u-leaving; key down; shot 11-omlaag-tv; key start; sleep .6; shot 12-tv-uit; key back; sleep .6; key up; key up; shot 13-heating; key start; shot 14-verwarming
key up; key up; tap 158 320; tap 258 320; tap 258 320; shot 15-plus; swipe 250 120; shot 16-veeg; key back; shot 17-terug; key start; tap 208 170; sleep 1.6; shot 18-gezet; sleep 3; said "08:00"
start '2027-01-02 12:30:00'; tv "on 14"; app home
merk "12:30"; shot 20-1230-tv-aan; key start; sleep .6; shot 21-tv; key back; sleep .5; tap 328 139; shot 22-thuis; tap 208 208; sleep 1.6; shot 23-welkom; sleep 3; app home; tap 328 277; tap 328 277; sleep 1.6; shot 24-lampen; sleep 3; said "12:30"
tv unavailable; app home; shot 25-offline
merk "zonder telefoon openen"; tv "on 12"; ble 133; pkill -f monkeydo; monkeydo /tmp/home.prg fr265 >> /tmp/app.log 2>&1 & sleep 26; shot 30-openen-zonder; tap 208 208; sleep 1; shot 31-opnieuw-zonder; ble 158; tap 208 208; sleep 3; shot 32-weer; tap 208 70; sleep 1; shot 33-tv; said "zonder telefoon"
merk "drukke telefoon: meteen op START bij de lampen"; echo 3 > /tmp/traagkijk; app druk .1; key down; key down; key start; sleep 6; shot 34-druk; rm /tmp/traagkijk; said "druk"
merk "na een tijd niets"; tv "on 12"; open kort; sleep 8; shot 40-open; sleep 8; shot 41-dicht; said "kort"
echo "== niet ingesteld, tegel en wijzerplaat"
app leeg; shot 50-instellen; app echt; shot 51-tegel; tap 208 100; sleep 3; shot 52-uit-tegel; tap 208 70; sleep 1; shot 53-tv-uit-tegel; key back; sleep .6; shot 54-menu
app face; shot 55-wijzerplaat; xdotool mousemove 323 465 mousedown 1; sleep 1.6; xdotool mouseup 1; sleep 3; shot 56-vasthouden 631x921+0+0; said "vasthouden"
merk "fouten in het menu"
for m in 401 404 html; do echo $m > /tmp/mode; app home; shot "60-$m"; done; echo ok > /tmp/mode
echo "== nagebootste Home Assistant"; cat /tmp/ha.log
