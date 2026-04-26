#!/usr/bin/env bash
# Generate a complete favicon set for a TanStack Start project.
#
# Usage: generate-favicons.sh <source-image> <output-dir>
#
# The output dir should be the project's `public/` directory (or whatever Vite's
# `publicDir` is set to). Files are written next to one another and overwrite
# anything already there.
#
# IMPORTANT: `-background none` MUST appear BEFORE the input file so that
# transparency is preserved when rasterizing SVGs. Putting it after results in
# a white background.

set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "usage: $0 <source-image> <output-dir>" >&2
  exit 64
fi

SRC="$1"
OUT="$2"

if [[ ! -f "$SRC" ]]; then
  echo "error: source image not found: $SRC" >&2
  exit 66
fi

if ! command -v magick >/dev/null 2>&1; then
  echo "error: ImageMagick v7+ is required (command: 'magick'). Install via 'brew install imagemagick' or 'apt install imagemagick'." >&2
  exit 69
fi

mkdir -p "$OUT"

# Multi-resolution .ico (16/32/48) — what legacy browsers and Windows pin tiles ask for.
magick -background none "$SRC" \
  \( -clone 0 -resize 16x16 \) \
  \( -clone 0 -resize 32x32 \) \
  \( -clone 0 -resize 48x48 \) \
  -delete 0 -alpha on \
  "$OUT/favicon.ico"

# PNG sizes used by modern browsers via <link rel="icon" sizes="...">.
magick -background none "$SRC" -resize 16x16  -alpha on "$OUT/favicon-16x16.png"
magick -background none "$SRC" -resize 32x32  -alpha on "$OUT/favicon-32x32.png"
magick -background none "$SRC" -resize 96x96  -alpha on "$OUT/favicon-96x96.png"

# iOS home-screen icon. Apple ignores transparency and composites onto white,
# so a tightly-cropped logo will look fine; for a logo with breathing room,
# the source should already include it.
magick -background none "$SRC" -resize 180x180 -alpha on "$OUT/apple-touch-icon.png"

# PWA / Android home-screen icons. Marked `purpose: "maskable"` in the manifest,
# so the source should ideally have a centered safe zone (~80% of canvas).
magick -background none "$SRC" -resize 192x192 -alpha on "$OUT/web-app-manifest-192x192.png"
magick -background none "$SRC" -resize 512x512 -alpha on "$OUT/web-app-manifest-512x512.png"

# If the source is itself an SVG, copy it through. Modern browsers prefer
# <link rel="icon" type="image/svg+xml"> because it stays sharp at any DPI.
case "$SRC" in
  *.svg|*.SVG)
    cp "$SRC" "$OUT/favicon.svg"
    ;;
esac

echo "Generated favicons in: $OUT"
