# Gitarrenlehrer

Native macOS-App (SwiftUI, ab macOS 14) zum Gitarrelernen: Stimmgerät, Ton- und Akkorderkennung übers Mikrofon,
Kurs in sechs Stufen, ein Kapitel zu Spieltechniken, dazu Rock und Metal mit eigenen Riffs, vier eigenen Metal-Songs und gemeinfreien Liedern.
Eigene Tab-Dateien lassen sich importieren. Das Griffbrett ist immer sichtbar.

```bash
./scripts/build-app.sh
```

```bash
open dist/Gitarrenlehrer.app
```

```bash
./scripts/test.sh
```

Das Icon entsteht aus `scripts/make-icon.swift`:

```bash
./scripts/make-icon.sh
```

## Aufbau

- `Sources/GuitarCore`: Musiklogik, Erkennung, Kursinhalte (`Course.swift`). Ohne Oberfläche und Mikrofon, getestet.
- `Sources/GuitarCoach`: App. `Theme.swift` enthält Farben und Schriftgrößen.

## Songs importieren

- Lesbar: Guitar Pro 7 und 8 (`.gp`) und MusicXML (`.musicxml`, `.xml`, `.mxl`). Ältere Guitar-Pro-Dateien (`.gp3` bis `.gpx`) vorher als MusicXML exportieren.
- Songs liegen nur lokal in `~/Library/Application Support/Gitarrenlehrer/Songs`, nicht im Repository.
- Alles wird auf normale Stimmung und 15 Bünde gebracht. Bendings, Vorschlagsnoten und Sprünge wie „D.C. al Coda“ fehlen.

## Gut zu wissen

- Die App ist nur lokal signiert. Nach jedem Neubau fragt macOS erneut nach dem Mikrofon.
- Das Mikrofon hört Tonhöhen, nicht Saiten: Derselbe Ton auf einer anderen Saite zählt auch als richtig.
- „Spielen“ bewertet den Rhythmus, „Üben“ nicht. Die Noten warten an der Linie, bis der Ton kommt.
- Techniken: Das Mikrofon hört Schlagrichtung und Fingerbewegung nicht. Neu angeschlagene oder ungedämpfte Töne geben nur einen Hinweis, sie halten nicht an.
- „Einmessen“ speichert die Verzögerung je Mikrofon.
- Die Tests nutzen synthetische Klänge. Schwellenwerte stehen in `ChordDetector.swift`, `OnsetDetector.swift`, `Practice.swift`, `PlaySession.swift` und `Technique.swift`.
