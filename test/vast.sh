#!/bin/bash
VARIANTEN="home"; source test/kop2.sh
# Vegen in een eigen tempo: de tijd tussen de zes stapjes is het eerste getal
tempo() { local t=$1; shift; xdotool mousemove $(at "$1" "$2") mousedown 1; for i in 1 2 3 4 5 6; do sleep "$t"; xdotool mousemove $(at $(($1 + ($3 - $1) * i / 6)) $(($2 + ($4 - $2) * i / 6))); done; }
start '2027-01-01 20:30:00'; tv "on 12"; open home
merk "12 keer vasthouden, snel (0,09 s): omlaag, omhoog, links, rechts, drie rondes"
for r in 1 2 3; do for g in "208 120 208 220" "208 290 208 190" "290 208 190 208" "130 208 230 208"; do tempo .015 $g; sleep .9; xdotool mouseup 1; sleep 1.3; done; done
merk "8 keer vasthouden, rustiger (0,2 s): omlaag, omhoog, links, rechts, twee rondes"
for r in 1 2; do for g in "208 120 208 220" "208 290 208 190" "290 208 190 208" "130 208 230 208"; do tempo .033 $g; sleep .9; xdotool mouseup 1; sleep 1.3; done; done
merk "8 korte vegen van 50 punten, vasthouden"
for r in 1 2; do for g in "208 180 208 230" "208 240 208 190" "240 208 190 208" "180 208 230 208"; do tempo .02 $g; sleep .9; xdotool mouseup 1; sleep 1.3; done; done; said "vast"
merk "12 gewone swipes: omlaag, omhoog, links, rechts, drie rondes"
for r in 1 2 3; do for g in "208 120 208 220" "208 290 208 190" "290 208 190 208" "130 208 230 208"; do tempo .02 $g; xdotool mouseup 1; sleep 1.1; done; done; said "gewoon"
merk "lang op + met een schuivende vinger"
for d in 8 14 20; do xdotool mousemove $(at 346 200) mousedown 1; sleep .15; for i in 1 2 3 4; do sleep .04; xdotool mousemove $(at $((346 + i)) $((200 + d * i / 4))); done; sleep 1; xdotool mouseup 1; sleep 2.5; done; shot 01-rust; said "schuiven"
merk "gewone tikken op alle knoppen"; for k in "277 88" "346 208" "70 208" "208 208" "139 328" "277 328"; do tap $k; sleep 1.2; done; sleep 6; said "tikken"
echo "== nagebootste Home Assistant"; cat /tmp/ha.log
