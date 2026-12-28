#!/bin/zsh
# Baut dist/Gitarrenlehrer.app, lokal signiert (ad hoc).
set -e
cd "${0:A:h}/.."
swift build -c release --product GuitarCoach
app=dist/Gitarrenlehrer.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp scripts/AppIcon.icns "$app/Contents/Resources/"
# Neue Datei statt Überschreiben, sonst beendet macOS eine laufende App.
rm -f "$app/Contents/MacOS/GuitarCoach"
cp "$(swift build -c release --show-bin-path)/GuitarCoach" "$app/Contents/MacOS/"
cp scripts/Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"
echo "Fertig: $app"
