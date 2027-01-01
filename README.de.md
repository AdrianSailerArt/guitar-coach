<p align="center">
  <img src="docs/logo.png" width="160" alt="Logo: buntes Plektrum mit schwingender Saite auf einem Gitarrenhals">
</p>

<h1 align="center">Guitar Coach</h1>

<p align="center"><a href="README.md">English</a> · <b>Deutsch</b></p>

<p align="center">
  Gitarre lernen auf dem Mac. Die App hört dir übers Mikrofon zu und sagt dir, ob der Ton stimmt.
</p>

<p align="center">
  <a href="https://ko-fi.com/adriansailerart"><img src="docs/ko-fi-de.svg" height="44" alt="Auf Ko-fi unterstützen"></a>
</p>

<p align="center">
  <a href="#installieren">Installieren</a> ·
  <a href="#loslegen">Loslegen</a> ·
  <a href="#eigene-songs-importieren">Songs importieren</a> ·
  <a href="#häufige-fragen">Häufige Fragen</a> ·
  <a href="#entwickeln">Entwickeln</a>
</p>

![Spielmodus: Farbige Noten laufen auf sechs Saiten zu einer weißen Linie, darunter zeigt das Griffbrett den nächsten Ton](docs/play-de.jpg)

Du hast noch nie Gitarre gespielt? Die App fängt bei der Haltung an und bringt dich mit einem Finger zum ersten Lied.

## Was die App kann

### Für den Anfang

- **Geführter Start:** Mikrofon testen, Gitarre stimmen, bei der passenden Stufe einsteigen.
- **Grundlagen mit Zeichnungen:** Teile der Gitarre, Haltung, Plektrum, Saiten und Bünde, Griffbilder.
- **Erstes Lied mit einem Finger:** kleine Griffe auf drei Saiten, die später zu vollen Akkorden wachsen.

![Grundlagen-Lektion „Gut sitzen“: Zeichnung einer sitzenden Person mit Gitarre, daneben fünf nummerierte Hinweise](docs/basics-de.jpg)

### Lektionen und Songs

- **Kurs in sechs Stufen nach den Grundlagen:** von den leeren Saiten über offene Akkorde, Barré und Blues bis zu Jazzverbindungen und Tonleitern über den ganzen Hals.
- **Liederbuch:** zehn alte Lieder von „Bruder Jakob“ bis „Stille Nacht“ mit Akkorden und Melodie. Das Lied läuft durch, du schlägst im Takt an und singst oder summst dazu. Nach passenden Lektionen sagt dir die App, welches Lied du jetzt kannst.
- **Techniken:** zwölf Lektionen zu Schlagmustern, Hammer-on, Pull-off, Slide, Bending und Palm Mute.
- **Rock und Metal:** eigene Riffs und Übungen, gemeinfreie Stücke wie „House of the Rising Sun“ und „Für Elise“ sowie vier eigens geschriebene Metal-Songs.
- **Eigene Songs:** Tab-Dateien aus Guitar Pro 7 und 8 oder als MusicXML importieren.
- **Alle Griffe eines Songs auf einen Blick:** nach Abschnitt sortiert, ein Klick spielt den Griff vor.

![Lektionsübersicht: links Grundlagen, sechs Stufen, Techniken und Songs, rechts die Lektionen zu offenen Akkorden](docs/lessons-de.jpg)

### Üben und Spielen

- **Üben** wartet auf den richtigen Ton oder Akkord. Griffbild, Hand und Griffbrett zeigen, welcher Finger wohin gehört.
- **Hilfe bei Fehlern:** nennt Saite, Bund und Finger, etwa „Die D-Saite klingt leer“. Klappt ein Griff dreimal nicht, prüfst du ihn Saite für Saite.
- **Spielen** zeigt eine Notenbahn und bewertet auch deinen Rhythmus.
- **Stimmgerät:** zeigt je Saite, ob du spannen oder lockern musst.
- **Für Linkshänder:** Griffbrett, Griffbilder und Zeichnungen lassen sich spiegeln.
- **Deutsch und Englisch:** jederzeit umschaltbar, auch Notennamen (H oder B) und alle Lektionen.

![Übungsmodus mit „O du lieber Augustin“: großer Akkordname, Griffbild mit einem Finger und Griffbrett](docs/song-de.jpg)

### Dranbleiben

- **Tagesziel und Verlauf:** zählt nur die Zeit, in der du wirklich spielst.
- **Wiederholen:** schlägt Lektionen vor, die noch wackeln oder lange her sind. Übersprungene gelten erst als geschafft, wenn du sie ganz spielst.

![Fortschritt mit Tagesziel, Übungszeit der letzten sieben Tage und zwei Lektionen zum Wiederholen](docs/progress-de.jpg)

## Installieren

**Du brauchst:** macOS 14 oder neuer, einen Mac mit Apple-Chip oder Intel und ein Mikrofon. Das eingebaute des Mac reicht.

1. Lade die Datei `Guitar-Coach-….zip` aus der [neuesten Version](https://github.com/AdrianSailerArt/guitar-coach/releases/latest) und öffne sie.
2. Zieh `Guitar Coach.app` in deine Programme und öffne sie. macOS blockiert sie beim ersten Mal.
3. Klick in der Meldung auf „Fertig“, **nicht** auf „In den Papierkorb legen“.
4. Öffne Systemeinstellungen → Datenschutz & Sicherheit, scroll nach unten und klick neben Guitar Coach auf „Dennoch öffnen“. Bestätige mit Passwort oder Touch ID.

Das machst du nur einmal je Version. Die Warnung erscheint, weil die App nicht bei Apple registriert ist. Apple hat sie also nicht geprüft. Willst du sie lieber nicht freigeben, kannst du den Code lesen und die [App selbst bauen](#selbst-bauen).

## Loslegen

Beim ersten Start führt dich die App in drei Schritten zur ersten Übung:

1. **Begrüßung:** Wähle Sprache, Spielhand und deine Erfahrung. Davon hängt ab, bei welcher Stufe du einsteigst.
2. **Mikrofon testen:** Erlaube den Zugriff, wenn macOS danach fragt, und schlage dreimal eine Saite an.
3. **Gitarre stimmen:** Die App führt dich von der tiefen zur hohen Saite. Danach beginnt deine erste Lektion.

![Begrüßung mit Fragen zu Sprache, Spielhand und Erfahrung](docs/start-de.jpg)

Gut zu wissen:

- Die Lektionen öffnest du mit `⌘L`. Dort kannst du die Sprache umschalten, bei einer anderen Stufe einsteigen und die Einführung noch einmal ansehen.
- Miss vor dem ersten „Spielen“ dein Mikrofon ein. Erst dann stimmen „zu früh“ und „zu spät“.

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
Fortschritt, Übungszeiten und Einstellungen bleiben lokal, importierte Songs liegen in `~/Library/Application Support/Guitar Coach/Songs`.

## Häufige Fragen

**Die App hört mich nicht.**
Prüfe unter Systemeinstellungen → Datenschutz & Sicherheit → Mikrofon, ob der Zugriff erlaubt ist, und starte die App neu.

**macOS fragt nach einem Update wieder nach dem Mikrofon.**
Das ist normal. Die App ist nicht mit einem Apple-Entwicklerzugang signiert, deshalb hält macOS jede neue Version für eine neue App.

**Ein Ton zählt, obwohl ich ihn auf einer anderen Saite gespielt habe.**
Das Mikrofon hört Tonhöhen, keine Saiten. Derselbe Ton an anderer Stelle gilt auch als richtig.

**Erkennt die App, ob ich eine Technik sauber spiele?**
Nur zum Teil. Schlagrichtung und Fingerbewegung hört sie nicht. Neu angeschlagene oder ungedämpfte Töne geben einen Hinweis, halten dich aber nicht auf.

## Entwickeln

Swift und SwiftUI, ohne fremde Pakete.

### Selbst bauen

Du brauchst [Xcode](https://apps.apple.com/de/app/xcode/id497799835) 16 oder neuer.

```bash
git clone https://github.com/AdrianSailerArt/guitar-coach.git
```

```bash
cd guitar-coach && ./scripts/build-app.sh
```

```bash
open "dist/Guitar Coach.app"
```

### Aufbau

- `Sources/GuitarCore`: Musiklogik, Erkennung, Import und Kursinhalte (`Course.swift`). Ohne Oberfläche und Mikrofon, dadurch testbar.
- `Sources/GuitarCore/Songs/SongBook.swift`: Lieder mit Melodie und Akkorden. Texte trägst du in `Lyrics.swift` ein, noch ist dort keiner hinterlegt.
- `Sources/GuitarCoach`: die App. Farben und Schriftgrößen stehen in `Theme.swift`.
- `Sources/GuitarCore/Language.swift`: Sprachumschaltung. Texte stehen auf Deutsch und Englisch nebeneinander: `tr("…", "…")` in Ansichten, `Localized("…", "…")` in Lektionen und Songs.
- `Tests/GuitarCoreTests`: Tests mit synthetischen Klängen. Echte Gitarren und Mikrofone können sich anders verhalten.

Tests starten:

```bash
./scripts/test.sh
```

Download-Paket für Apple-Chips und Intel bauen:

```bash
./scripts/package.sh
```

Icon und Logo neu zeichnen (Vorlage: `scripts/make-icon.swift`):

```bash
./scripts/make-icon.sh
```

Die Schwellenwerte der Erkennung stehen in `ChordDetector.swift`, `OnsetDetector.swift`, `Practice.swift`, `PlaySession.swift` und `Technique.swift`.

Fehler gefunden oder eine Idee? Schreib ein [Issue](https://github.com/AdrianSailerArt/guitar-coach/issues). Bei Problemen mit der Erkennung helfen Mac-Modell, Mikrofon und die Lektion.

## Unterstützen

Guitar Coach ist kostenlos. Wenn dir die App gefällt, kannst du mich [auf Ko-fi unterstützen](https://ko-fi.com/adriansailerart). Danke!

## Lizenz

[MIT](LICENSE). Du darfst den Code verwenden, ändern und weitergeben, solange der Lizenztext dabei bleibt.
