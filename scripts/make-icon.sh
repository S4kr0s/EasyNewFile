#!/bin/zsh
# Rebuilds Resources/AppIcon.icns from the 1024 px icon exported by the AppIcons project
# (~/Projects/AppIcons: python3 gen/export.py EasyNewFile -> Apps/EasyNewFile.png).
set -euo pipefail
cd "${0:A:h}/.."
SRC=${1:-$HOME/Projects/AppIcons/Apps/EasyNewFile.png}
SET=$(mktemp -d)/AppIcon.iconset; mkdir -p "$SET"
for size in 16 32 128 256 512; do
    sips -z $size $size "$SRC" --out "$SET/icon_${size}x${size}.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) "$SRC" --out "$SET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o Resources/AppIcon.icns
rm -rf "${SET:h}"
echo "Wrote Resources/AppIcon.icns from $SRC"
