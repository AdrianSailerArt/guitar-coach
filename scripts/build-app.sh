#!/bin/zsh
# Baut dist/Guitar Coach.app, lokal signiert (ad hoc). Argumente gehen an swift build.
set -e
cd "${0:A:h}/.."
swift build -c release --product GuitarCoach "$@"
app="dist/Guitar Coach.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp scripts/AppIcon.icns "$app/Contents/Resources/"
# Texte, die macOS selbst anzeigt, etwa die Frage nach dem Mikrofon.
cp -R scripts/en.lproj scripts/de.lproj "$app/Contents/Resources/"
# Neue Datei statt Überschreiben, sonst beendet macOS eine laufende App.
rm -f "$app/Contents/MacOS/GuitarCoach"
cp "$(swift build -c release --show-bin-path "$@")/GuitarCoach" "$app/Contents/MacOS/"
cp scripts/Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"
echo "Fertig: $app"
