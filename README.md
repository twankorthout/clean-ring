# Clean Ring, wijzerplaat voor de Garmin Forerunner 265

Een rustige wijzerplaat: tijd, datum, zonsopkomst of zonsondergang, hartslag, stappen en batterij, met een ring die de dag volgt.

GitHub bouwt de wijzerplaat bij elke wijziging. Dat staat in `.github/workflows/build.yml`.

## Goed om te weten

- **Zontijden:** het horloge gebruikt de plaats van het weerbericht of je laatste gps-plaats. Zolang het die niet kent, rekent de wijzerplaat met midden-Nederland.
- **Always-on:** alleen grijstinten. Het beeld schuift elke minuut een paar pixels, tegen inbranden.
- **Kleuren en maten** staan bovenaan in `source/CleanRingView.mc`.
- **Lettertype:** Outfit, met de open licentie in `OFL-Outfit.txt`.
