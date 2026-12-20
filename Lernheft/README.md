# Lernheft
Macht aus Themen, Fotos oder PDFs ein Heft zum Üben: Lernzettel, Karteikarten, Quiz, Lückentext, Zuordnen, Lernplan und Abi-Bereich.

Öffentliche Version: https://tym0o.github.io/Lernheft/

## Zwei Versionen
Beide benutzen dieselbe `index.html`. Die Seite merkt selbst, ob Claude eingebaut ist.

| | GitHub Pages | claude.ai |
|---|---|---|
| Heft erstellen | Auftrag zu Claude kopieren, Antwort einfügen | direkt auf der Seite |
| Karteikarten, Quiz, Lückentext, Zuordnen, Lernplan, Abi | ja | ja |
| Leeres Blatt, Erklär es mir, Probeklausur, Fragen stellen | nein | ja |
| Gespeichert | im jeweiligen Browser | beim Besitzer im Claude-Konto, bei Gästen im jeweiligen Browser |

## Warum ist Claude auf GitHub nicht eingebaut?
Die Seite kann das Claude-Konto der Besucher nur benutzen, wenn sie auf claude.ai läuft. GitHub Pages zeigt nur die fertige Datei an und hat keine Verbindung zu diesem Konto.

Auf claude.ai meldet sich jeder mit seinem eigenen Claude-Konto an und verbraucht sein eigenes Limit. Die Version dort ist im Moment privat. Andere können sie erst öffnen, wenn der Besitzer sie über „Teilen“ freigibt.

Claude direkt auf der GitHub-Adresse bräuchte einen eigenen Server und einen bezahlten API-Zugang. Die Kosten für alle Besucher würde dann der Betreiber zahlen.

## Hefte mitnehmen
„Heft teilen“ kopiert ein Heft als Code. Auf einem anderen Gerät oder bei Freunden kommt es über „Heft-Code einfügen“ wieder rein, ohne Lernstand.

## Ändern
Nach einer Änderung an der `index.html` beide Versionen aktualisieren: GitHub über `Websites veroeffentlichen.cmd`, die Seite auf claude.ai über Claude.
