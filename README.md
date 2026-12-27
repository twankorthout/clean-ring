# Clean Ring voor de Garmin Forerunner 265

Twee apps die bij elkaar horen:

- **Clean Ring** is een rustige wijzerplaat: tijd, datum, zonsopkomst of zonsondergang, hartslag, stappen en batterij. De ring is één etmaal, met 12:00 bovenaan en middernacht onderaan. De stip staat op het moment van nu.
- **Home** (map `home-app`) bedient Home Assistant met zes knoppen op diezelfde ring. Elke knop staat bij het uur waarop je hem het meest gebruikt, dus de juiste is al gekozen als je de app opent.

Houd de wijzerplaat ingedrukt om Home te openen.

## Op je horloge zetten zonder computer

1. Log in op [apps-developer.garmin.com](https://apps-developer.garmin.com) met je Garmin-account en kies *Upload an App*.
2. Upload het `.iq`-bestand en zet *Beta App* aan. Dan ziet alleen jij de app.
3. Open op je telefoon `https://apps.garmin.com/en-US/apps/` met daarachter het nummer uit het adres van je app. De app Connect IQ opent en daar kun je installeren.

Een nieuwe versie upload je bij de bestaande app, met een hoger versienummer.

## Home instellen

Open Home in de app Connect IQ op je telefoon, ga naar de instellingen en vul in:

- **Home Assistant address:** het https-adres van je Home Assistant.
- **Access token:** een token met lange levensduur, uit je profiel in Home Assistant onder *Security*. Zet dit token nooit in deze repository.

Home Assistant heeft twee dingen nodig:

- **`sensor.horloge`** met de stand in huis, als acht stukjes met een streep ertussen: lampen (`on` of `off`), stofzuiger, temperatuur binnen, ingestelde temperatuur, temperatuur bij slapen, bij weg en bij thuis, en `1` als het donker is. Bijvoorbeeld `on|docked|18.5|19|17|15|19|1`.
- **`script.horloge`** met het veld `button` (`vacuum`, `home`, `lights`, `sleep`, `heating` of `leaving`) en bij `heating` ook `temperature`.

Wat een knop doet, bepaal je dus in Home Assistant. Daarvoor hoeft de app niet opnieuw gebouwd te worden.

## Bouwen

GitHub controleert bij elke wijziging op `main` of beide apps nog bouwen. Dat gebeurt met een tijdelijke sleutel.

Garmin accepteert een nieuwe versie alleen als die met dezelfde ontwikkelaarssleutel is ondertekend als de eerste. Clean Ring kan Home ook alleen openen als beide met die sleutel zijn ondertekend. De sleutel staat bewust niet in deze repository.

## Goed om te weten

- **Zontijden:** het horloge gebruikt de plaats van het weerbericht of je laatste gps-plaats. Zolang het die niet kent, rekenen beide apps met midden-Nederland.
- **Always-on:** alleen grijstinten. Het beeld schuift elke minuut een paar pixels, tegen inbranden.
- **Telefoon:** Home stuurt alles via Garmin Connect op je telefoon, dus die moet in de buurt zijn.
- **Kleuren en maten** staan bovenaan in `source/CleanRingView.mc` en `home-app/source/HomeView.mc`.
- **Lettertype:** Outfit, met de open licentie in `OFL-Outfit.txt`.
