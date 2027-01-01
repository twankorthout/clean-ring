#!/bin/bash
VARIANTEN="home terug doof plaatje"; source test/kop2.sh
start '2027-01-01 20:30:00'; tv "on 12"; app home
shot 10-menu; merk "menu: tik op TV"; tap 208 70; sleep .6; shot 11-tv
merk "swipes: omlaag, rechts, omhoog, links"
veeg 208 120 208 220; sleep .05; shot 12-omlaag; sleep 1; veeg 120 208 230 208; sleep 1; shot 13-na-rechts; veeg 208 300 208 200; sleep 1; veeg 300 208 200 208; sleep 1
merk "drie keer snel omlaag"; veeg 208 120 208 220; sleep .15; veeg 208 120 208 220; sleep .15; veeg 208 120 208 220; sleep 2
merk "vasthouden omlaag, 2 s"; houd 208 120 208 220 2 14-vast; sleep 1
merk "vasthouden rechts vanaf de min"; houd 70 208 200 208 1.5 15-vast-rechts; sleep 1
merk "trage verbinding: klik, dan kort vasthouden"; echo 2.5 > /tmp/traag; veeg 208 120 208 220; sleep .2; houd 208 120 208 220 .9; sleep 6; echo .6 > /tmp/traag
merk "OK, terug, harder 3x, zachter"; tap 208 208; shot 16-ok; sleep .6; tap 277 88; shot 17-terug; sleep .6; tap 346 208; tap 346 208; tap 346 208; shot 18-harder; sleep 2; tap 70 208; shot 19-zachter; sleep 3
merk "toetsen UP, UP, DOWN, START"; key up; key up; shot 20-up; sleep 1; key down; sleep 1; key start; shot 21-home; sleep 1
merk "YouTube en Vod"; echo 1.5 > /tmp/traag; tap 139 328; shot 22-youtube; sleep 3; tap 277 328; shot 23-vod; sleep 4; echo .6 > /tmp/traag; shot 24-rust
merk "uit, swipe, aan met START"; tap 139 88; shot 25-uit; sleep 6; shot 26-uit-rust; veeg 208 120 208 220; sleep 1; key start; shot 27-aan; sleep 6
merk "uit en aan met een tik"; tap 139 88; sleep 1; tap 208 208; sleep 1; shot 28-weer-aan; sleep 5
merk "BACK naar het menu en weer terug"; key back; sleep .5; shot 29-menu; sleep 1; tap 208 70; sleep .5; shot 30-tv-weer
merk "vasthouden en meteen weg"; echo 1.5 > /tmp/traag; houd 208 120 208 220 1; key back; sleep 4; shot 31-menu; echo .6 > /tmp/traag; said "gewoon"
merk "fouten"; tap 208 70; sleep .5; echo 500 > /tmp/mode; veeg 208 120 208 220; sleep 2; shot 32-500; echo ok > /tmp/mode; tap 208 208; sleep 1.5; shot 33-hersteld; veeg 208 120 208 220; sleep 1.5
echo hang > /tmp/mode; veeg 208 120 208 220; sleep 22; shot 34-stil; echo ok > /tmp/mode; key start; sleep 2; shot 35-hersteld; said "fouten"
echo "== horloge sluit bij een swipe naar rechts"
tv "on 12"; open terug; merk "terug: swipe rechts, 3x flits rechts elk 0,6 s, omlaag, BACK"; veeg 120 208 230 208; sleep .2; shot 41-net-na; sleep 1.5; for i in 1 2 3; do flits 150 208 260 208; sleep .6; done; sleep 2; shot 42-daarna; veeg 208 120 208 220; sleep 1.5; key back; sleep 1; shot 44-menu; said "terug"
tv "on 12"; open doof; merk "doof: flits rechts, na 2 s vijf keer BACK vlak na elkaar"; flits 150 208 260 208; sleep 2; shot 46-open; for i in 1 2 3 4 5; do xdotool mousemove 568 608 mousedown 1; sleep .1; xdotool mouseup 1; sleep .35; done; sleep 1; shot 47-dicht; said "doof"
echo "== eigen plaatje"
tv "on 12"; open plaatje; shot 50-plaatje; tap 139 328; shot 51-plaatje-aan; said "plaatje"
echo "== nagebootste Home Assistant"; cat /tmp/ha.log
