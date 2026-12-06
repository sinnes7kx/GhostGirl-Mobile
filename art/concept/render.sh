#!/usr/bin/env bash
# Renders every board in boards/ to png/ with headless Edge (Chromium renders SVG + embedded PNGs correctly;
# ImageMagick's built-in SVG renderer does not).
set -e
cd "$(dirname "$0")"
EDGE="/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
HERE="$(pwd -W 2>/dev/null || pwd)"
mkdir -p png
for f in boards/*.svg; do
  n="$(basename "$f" .svg)"
  "$EDGE" --headless=new --disable-gpu --hide-scrollbars --window-size=1600,1000 \
    --screenshot="$HERE/png/$n.png" "file:///$HERE/$f" >/dev/null 2>&1
  echo "rendered png/$n.png"
done
