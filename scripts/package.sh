#!/bin/zsh
# Baut das Download-Paket dist/Guitar-Coach-<Version>.zip für Apple-Chips und Intel.
set -e
cd "${0:A:h}/.."
./scripts/build-app.sh --arch arm64 --arch x86_64
app="dist/Guitar Coach.app"
archs=$(lipo -archs "$app/Contents/MacOS/GuitarCoach")
[[ $archs == *arm64* && $archs == *x86_64* ]] || { echo "Nicht für beide Prozessoren gebaut: $archs" >&2; exit 1 }
codesign --verify --deep --strict "$app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
zip="dist/Guitar-Coach-$version.zip"
rm -f "$zip"
ditto -c -k --keepParent "$app" "$zip"
shasum -a 256 "$zip"
echo "Fertig: $zip"
