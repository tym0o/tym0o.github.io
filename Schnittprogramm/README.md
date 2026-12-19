# Schnittprogramm
https://tym0o.github.io/Schnittprogramm/

Videos direkt im Browser schneiden, am Laptop und am Handy. Die Videos bleiben auf dem Gerät.

## Export
- **Genau** dekodiert und kodiert jedes Bild neu (WebCodecs, über [Mediabunny](https://mediabunny.dev)).
- **Blitz** kopiert die fertigen Bilddaten und braucht meist nur Sekunden. Schnitte rutschen dabei auf das nächste Schlüsselbild. Mit Text, Farben, Blenden, Drehen, anderem Tempo oder unterschiedlichen Videos rechnet Blitz stattdessen in höchstens 720p mit 30 Bildern pro Sekunde.

Beides braucht ein aktuelles Chrome, Edge oder Safari.

## YouTube-Import (Windows)
1. `YouTube-Helfer starten.cmd` doppelt anklicken. Beim ersten Mal bietet er an, yt-dlp über winget zu installieren.
2. Das Fenster offen lassen und in Schnittplatz auf „+ YouTube“ klicken. Oder einen kopierten Link im Editor mit Strg+V einfügen.

Auf Wunsch startet der Helfer automatisch mit Windows. Rückgängig: Windows-Taste + R, `shell:startup`, Verknüpfung löschen.

Nur für eigene oder freigegebene Videos. Am Handy geht der Import nicht direkt.

Meldet YouTube plötzlich Fehler, hilft meist `winget upgrade yt-dlp.yt-dlp`.

## Tasten
Leertaste: Abspielen · S: Teilen · Entf: Löschen · D: Duplizieren · T: Text · M: Ton an/aus · ← →: Bild für Bild (Umschalt: 1 s) · Strg+Z / Strg+Y: Rückgängig / Wiederholen
