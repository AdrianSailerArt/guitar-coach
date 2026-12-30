<p align="center">
  <img src="docs/logo.png" width="160" alt="Logo: buntes Plektrum mit schwingender Saite auf einem Gitarrenhals">
</p>

<h1 align="center">Gitarrenlehrer</h1>

<p align="center">
  Gitarre lernen auf dem Mac. Die App hört dir übers Mikrofon zu und sagt dir, ob der Ton stimmt.
</p>

<p align="center">
  <a href="#installieren">Installieren</a> ·
  <a href="#loslegen">Loslegen</a> ·
  <a href="#eigene-songs-importieren">Songs importieren</a> ·
  <a href="#häufige-fragen">Häufige Fragen</a> ·
  <a href="#entwickeln">Entwickeln</a>
</p>

> **English:** A native macOS app for learning guitar. It listens through your microphone and checks notes, chords and timing.
> It includes a tuner, a step-by-step course, technique lessons, rock and metal riffs, and import for Guitar Pro 7/8 and MusicXML.
> The app and its lessons are in German only. To build it, install Xcode 16 or later and run `./scripts/build-app.sh`.

## Was die App kann

- **Stimmgerät:** zeigt je Saite, ob du spannen oder lockern musst.
- **Kurs in sechs Stufen:** von den leeren Saiten über offene Akkorde, Barré und Blues bis zu Jazzverbindungen und Tonleitern über den ganzen Hals.
- **Techniken:** zwölf Lektionen zu Schlagmustern, Hammer-on, Pull-off, Slide, Bending und Palm Mute.
- **Rock und Metal:** eigene Riffs und Übungen, gemeinfreie Stücke wie „House of the Rising Sun“ und „Für Elise“ sowie vier eigens geschriebene Metal-Songs.
- **Üben und Spielen:** „Üben“ wartet auf den richtigen Ton oder Akkord. „Spielen“ zeigt eine Notenbahn und bewertet auch deinen Rhythmus.
- **Eigene Songs:** Tab-Dateien aus Guitar Pro 7 und 8 oder als MusicXML importieren.
- **Griffbrett immer im Blick:** auf Wunsch für Linkshänder gespiegelt.

## Installieren

Eine fertige App zum Herunterladen gibt es noch nicht. Du baust sie selbst, das sind drei Befehle.

**Du brauchst:** macOS 14 oder neuer, [Xcode](https://apps.apple.com/de/app/xcode/id497799835) 16 oder neuer und ein Mikrofon. Das eingebaute des Mac reicht.

```bash
git clone https://github.com/AdrianSailerArt/guitar-coach.git
```

```bash
cd guitar-coach && ./scripts/build-app.sh
```

```bash
open dist/Gitarrenlehrer.app
```

Willst du die App behalten, zieh `Gitarrenlehrer.app` aus dem Ordner `dist` in deine Programme.

## Loslegen

1. Erlaube den Zugriff auf das Mikrofon, wenn macOS danach fragt.
2. Stimme deine Gitarre. Beim ersten Start öffnet sich das Stimmgerät.
3. Öffne mit `⌘L` die Lektionen und beginne mit Stufe 1. Kannst du schon spielen, steigst du direkt bei einer höheren Stufe ein.
4. Miss vor dem ersten „Spielen“ dein Mikrofon ein. Erst dann stimmen „zu früh“ und „zu spät“.

## Eigene Songs importieren

Zieh die Datei ins Fenster oder klick in den Lektionen auf „Importieren“.

| Format | Endung | Lesbar |
| --- | --- | --- |
| Guitar Pro 7 und 8 | `.gp` | ja |
| MusicXML | `.musicxml`, `.xml`, `.mxl` | ja |
| Ältere Guitar-Pro-Dateien | `.gp3`, `.gp4`, `.gp5`, `.gpx` | nein, vorher in Guitar Pro oder MuseScore als MusicXML exportieren |

Die App bringt alles auf normale Stimmung und 15 Bünde. Bendings, Vorschlagsnoten und Sprünge wie „D.C. al Coda“ fallen weg.

## Datenschutz

Die App nimmt nichts auf und schickt nichts ins Internet. Der Ton wird nur auf deinem Mac ausgewertet.
Fortschritt und Einstellungen bleiben lokal, importierte Songs liegen in `~/Library/Application Support/Gitarrenlehrer/Songs`.

## Häufige Fragen

**Die App hört mich nicht.**
Prüfe unter Systemeinstellungen → Datenschutz & Sicherheit → Mikrofon, ob der Zugriff erlaubt ist, und starte die App neu.

**macOS fragt nach jedem Bauen wieder nach dem Mikrofon.**
Das ist normal. Die App ist nur lokal signiert, deshalb hält macOS jeden Neubau für eine neue App.

**Ein Ton zählt, obwohl ich ihn auf einer anderen Saite gespielt habe.**
Das Mikrofon hört Tonhöhen, keine Saiten. Derselbe Ton an anderer Stelle gilt auch als richtig.

**Erkennt die App, ob ich eine Technik sauber spiele?**
Nur zum Teil. Schlagrichtung und Fingerbewegung hört sie nicht. Neu angeschlagene oder ungedämpfte Töne geben einen Hinweis, halten dich aber nicht auf.

## Entwickeln

Swift und SwiftUI, ohne fremde Pakete.

- `Sources/GuitarCore`: Musiklogik, Erkennung, Import und Kursinhalte (`Course.swift`). Ohne Oberfläche und Mikrofon, dadurch testbar.
- `Sources/GuitarCoach`: die App. Farben und Schriftgrößen stehen in `Theme.swift`.
- `Tests/GuitarCoreTests`: Tests mit synthetischen Klängen. Echte Gitarren und Mikrofone können sich anders verhalten.

Tests starten:

```bash
./scripts/test.sh
```

Icon und Logo neu zeichnen (Vorlage: `scripts/make-icon.swift`):

```bash
./scripts/make-icon.sh
```

Die Schwellenwerte der Erkennung stehen in `ChordDetector.swift`, `OnsetDetector.swift`, `Practice.swift`, `PlaySession.swift` und `Technique.swift`.

Fehler gefunden oder eine Idee? Schreib ein [Issue](https://github.com/AdrianSailerArt/guitar-coach/issues). Bei Problemen mit der Erkennung helfen Mac-Modell, Mikrofon und die Lektion.

## Lizenz

[MIT](LICENSE). Du darfst den Code verwenden, ändern und weitergeben, solange der Lizenztext dabei bleibt.
