# Clean Ring, wijzerplaat voor de Garmin Forerunner 265

Een rustige wijzerplaat: tijd, datum, zonsopkomst of zonsondergang, hartslag, stappen en batterij. De ring is één etmaal, met 12:00 bovenaan en middernacht onderaan. De stip staat op het moment van nu.

## Op je horloge zetten zonder computer

1. Log in op [apps-developer.garmin.com](https://apps-developer.garmin.com) met je Garmin-account en kies *Upload an App*.
2. Upload `clean-ring.iq` en zet *Beta App* aan. Dan ziet alleen jij de wijzerplaat.
3. Open op je telefoon `https://apps.garmin.com/en-US/apps/` met daarachter het nummer uit het adres van je app. De app Connect IQ opent en daar kun je installeren.

## Bouwen

GitHub controleert bij elke wijziging op `main` of de wijzerplaat nog bouwt. Dat gebeurt met een tijdelijke sleutel.

Garmin accepteert een nieuwe versie alleen als die met dezelfde ontwikkelaarssleutel is ondertekend als de eerste. Die sleutel staat bewust niet in deze repository.

## Goed om te weten

- **Zontijden:** het horloge gebruikt de plaats van het weerbericht of je laatste gps-plaats. Zolang het die niet kent, rekent de wijzerplaat met midden-Nederland.
- **Always-on:** alleen grijstinten. Het beeld schuift elke minuut een paar pixels, tegen inbranden.
- **Kleuren en maten** staan bovenaan in `source/CleanRingView.mc`.
- **Lettertype:** Outfit, met de open licentie in `OFL-Outfit.txt`.
