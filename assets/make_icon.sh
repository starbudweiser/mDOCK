#!/bin/zsh
# Refait l'icône de l'appli (.icns) et son catalogue (Assets.car), qui garde le fond coloré en icônes sombres.
set -euo pipefail
cd "$(dirname "$0")"
swift make_icon.swift mDOCK_1024.png
S=$(mktemp -d)/mDOCK.iconset; mkdir -p "$S"
for n in 16 32 128 256 512; do
  sips -z $n $n mDOCK_1024.png --out "$S/icon_${n}x${n}.png" >/dev/null
  sips -z $((n*2)) $((n*2)) mDOCK_1024.png --out "$S/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$S" -o mDOCK.icns
python3 "/Volumes/OWC 6To/TAF/DEV/_TOOLS/icone_catalogue.py" mDOCK_1024.png .
