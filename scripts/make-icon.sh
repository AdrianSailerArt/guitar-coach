#!/bin/zsh
# Erzeugt scripts/AppIcon.icns und docs/logo.png (für die README) aus make-icon.swift.
set -e
cd "${0:A:h}"
work=$(mktemp -d)
mkdir "$work/AppIcon.iconset"
swift make-icon.swift "$work/icon.png"
for size in 16 32 128 256 512; do
  sips -z $size $size "$work/icon.png" --out "$work/AppIcon.iconset/icon_${size}x${size}.png" >/dev/null
  sips -z $((size * 2)) $((size * 2)) "$work/icon.png" --out "$work/AppIcon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$work/AppIcon.iconset" -o AppIcon.icns
mkdir -p ../docs
sips -Z 512 "$work/icon.png" --out ../docs/logo.png >/dev/null
echo "$work/icon.png"
