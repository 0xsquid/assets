#!/bin/bash

# Usage: check-shape.sh <master image>...
# Exits 1 when an image is not square or has a transparent corner.

command -v rsvg-convert >/dev/null || { echo "rsvg-convert is required"; exit 1; }
MAGICK=$(command -v magick 2>/dev/null || command -v convert)
[ -n "$MAGICK" ] || { echo "ImageMagick is required (install via brew or apt)"; exit 1; }

RENDER_SIZE=256
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

failed=0

fail() {
    echo "✗ $1: $2"
    failed=1
}

for src in "$@"; do
    [ -f "$src" ] || continue

    png="$src"
    if [ "${src##*.}" = "svg" ]; then
        png="$TMP_DIR/render.png"
        if ! rsvg-convert -w "$RENDER_SIZE" --keep-aspect-ratio "$src" -o "$png"; then
            fail "$src" "cannot render the SVG"
            continue
        fi
    fi

    read -r width height corners <<< "$("$MAGICK" "$png" -alpha extract -format '%w %h %[fx:min(min(p{0,0},p{w-1,0}),min(p{0,h-1},p{w-1,h-1}))>0.99]' info:)"

    if [ "$width" != "$height" ]; then
        fail "$src" "is ${width}x${height}, not square. Use a square canvas."
    elif [ "$corners" != "1" ]; then
        fail "$src" "has a transparent corner. Fill the full canvas with a solid background, with no rounded corners."
    fi
done

exit $failed
