<p align="center">
  <img src="docs/logo.png" width="160" alt="Logo: colourful guitar pick with a vibrating string on a guitar neck">
</p>

<h1 align="center">Guitar Coach</h1>

<p align="center"><b>English</b> · <a href="README.de.md">Deutsch</a></p>

<p align="center">
  Learn guitar on your Mac. The app listens through your microphone and tells you whether you hit the right note.
</p>

<p align="center">
  <a href="https://ko-fi.com/adriansailerart"><img src="docs/ko-fi-en.svg" height="44" alt="Support on Ko-fi"></a>
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#get-started">Get started</a> ·
  <a href="#import-your-own-songs">Import songs</a> ·
  <a href="#faq">FAQ</a> ·
  <a href="#development">Development</a>
</p>

![Play mode: coloured notes move along six strings towards a white line, with the fretboard below showing the next note](docs/play-en.jpg)

Never played guitar before? The app starts with how to sit and takes you to your first song with one finger.

## What the app does

### For beginners

- **Guided start:** test your microphone, tune your guitar and begin at the right level.
- **Illustrated basics:** parts of the guitar, posture, holding a pick, strings and frets, chord diagrams.
- **First song with one finger:** small chords on three strings that later grow into full ones.

![Basics lesson “Sitting comfortably”: drawing of a seated person with a guitar next to five numbered hints](docs/basics-en.jpg)

### Lessons and songs

- **Course in six levels after the basics:** from open strings through open chords, barre and blues to jazz progressions and scales across the whole neck.
- **Songbook:** ten old songs from “Frère Jacques” to “Silent Night” with chords and melody. The song keeps going while you strum in time and sing or hum along. After matching lessons, the app tells you which song you can play now.
- **Techniques:** twelve lessons on strumming patterns, hammer-ons, pull-offs, slides, bends and palm muting.
- **Rock and metal:** original riffs and exercises, public-domain pieces such as “House of the Rising Sun” and “Für Elise”, and four metal songs written for the app.
- **Your own songs:** import tab files from Guitar Pro 7 and 8 or as MusicXML.
- **All chords of a song at a glance:** sorted by section, one click plays the chord.

![Lesson overview: basics, six levels, techniques and songs on the left, the open chord lessons on the right](docs/lessons-en.jpg)

### Practice and play

- **Practice** waits for the right note or chord. The chord diagram, hand and fretboard show which finger goes where.
- **Help with mistakes:** names the string, fret and finger, such as “The D string rings open”. If a chord fails three times, you can check it string by string.
- **Play** shows a note highway and rates your rhythm too.
- **Tuner:** shows for each string whether to tighten or loosen it.
- **For left-handers:** fretboard, chord diagrams and drawings can be mirrored.
- **German and English:** switch at any time, including note names (H or B) and all lessons.

![Practice mode with “Did You Ever See a Lassie?”: large chord name, one-finger chord diagram and fretboard](docs/song-en.jpg)

### Keep going

- **Daily goal and history:** counts only the time you actually spend playing.
- **Review:** suggests lessons that are still shaky or that you haven’t played for a while. Skipped lessons only count as done once you play them all the way through.

![Progress with daily goal, practice time over the last seven days and two lessons to review](docs/progress-en.jpg)

## Install

**You need:** macOS 14 or later, a Mac with an Apple chip or Intel, and a microphone. Your Mac’s built-in one is fine.

1. Download the `Guitar-Coach-….zip` file from the [latest release](https://github.com/AdrianSailerArt/guitar-coach/releases/latest) and open it.
2. Drag `Guitar Coach.app` into your Applications folder and open it. macOS will block it the first time.
3. Click “Done” in the message, **not** “Move to Trash”.
4. Open System Settings → Privacy & Security, scroll down and click “Open Anyway” next to Guitar Coach. Confirm with your password or Touch ID.

You only do this once per version. macOS shows the warning because the app isn’t registered with Apple, so Apple hasn’t checked it. If you’d rather not allow it, you can read the code and [build the app yourself](#build-it-yourself).

## Get started

The first time you open the app, it takes you to your first exercise in three steps:

1. **Welcome:** choose your language, playing hand and experience. Your experience decides which level you start at.
2. **Test the microphone:** allow access when macOS asks, then pluck a string three times.
3. **Tune your guitar:** the app guides you from the lowest to the highest string. Then your first lesson begins.

![Welcome screen asking for language, playing hand and experience](docs/start-en.jpg)

Good to know:

- Press `⌘L` to open the lessons. There you can switch the language, start at a different level and see the introduction again.
- Calibrate your microphone before you first use “Play”. Only then are “early” and “late” accurate.

## Import your own songs

Drag the file into the window or click “Import” in the lessons.

| Format | Extension | Readable |
| --- | --- | --- |
| Guitar Pro 7 and 8 | `.gp` | yes |
| MusicXML | `.musicxml`, `.xml`, `.mxl` | yes |
| Older Guitar Pro files | `.gp3`, `.gp4`, `.gp5`, `.gpx` | no, export them as MusicXML from Guitar Pro or MuseScore first |

The app converts everything to standard tuning and 15 frets. Bends, grace notes and jumps such as “D.C. al Coda” are left out.

## Privacy

The app records nothing and sends nothing to the internet. Sound is analysed only on your Mac.
Progress, practice times and settings stay local, imported songs are stored in `~/Library/Application Support/Guitar Coach/Songs`.

## FAQ

**The app can’t hear me.**
Check System Settings → Privacy & Security → Microphone to see whether access is allowed, then restart the app.

**macOS asks for the microphone again after an update.**
That is normal. The app is not signed with an Apple developer account, so macOS treats every new version as a new app.

**A note counts even though I played it on a different string.**
The microphone hears pitches, not strings. The same note in another place counts as right too.

**Can the app tell whether my technique is clean?**
Only in part. It can’t hear strumming direction or finger movement. Notes you pluck again or don’t mute give you a hint but don’t stop you.

## Development

Swift and SwiftUI, no third-party packages. Code comments are in German.

### Build it yourself

You need [Xcode](https://apps.apple.com/us/app/xcode/id497799835) 16 or later.

```bash
git clone https://github.com/AdrianSailerArt/guitar-coach.git
```

```bash
cd guitar-coach && ./scripts/build-app.sh
```

```bash
open "dist/Guitar Coach.app"
```

### Project structure

- `Sources/GuitarCore`: music logic, detection, import and course content (`Course.swift`). No interface or microphone, so it can be tested.
- `Sources/GuitarCore/Songs/SongBook.swift`: songs with melody and chords. Lyrics go into `Lyrics.swift`, which is still empty.
- `Sources/GuitarCoach`: the app. Colours and font sizes are in `Theme.swift`.
- `Sources/GuitarCore/Language.swift`: language switching. German and English texts sit side by side: `tr("…", "…")` in views, `Localized("…", "…")` in lessons and songs.
- `Tests/GuitarCoreTests`: tests with synthetic sounds. Real guitars and microphones may behave differently.

Run the tests:

```bash
./scripts/test.sh
```

Build the download package for Apple chips and Intel:

```bash
./scripts/package.sh
```

Redraw the icon and logo (source: `scripts/make-icon.swift`):

```bash
./scripts/make-icon.sh
```

The detection thresholds are in `ChordDetector.swift`, `OnsetDetector.swift`, `Practice.swift`, `PlaySession.swift` and `Technique.swift`.

Found a bug or have an idea? Open an [issue](https://github.com/AdrianSailerArt/guitar-coach/issues). For detection problems, please include your Mac model, microphone and the lesson.

## Support

Guitar Coach is free. If you enjoy it, you can [support me on Ko-fi](https://ko-fi.com/adriansailerart). Thank you!

## License

[MIT](LICENSE). You may use, change and share the code as long as the license text stays with it.
