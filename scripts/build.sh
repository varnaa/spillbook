#!/bin/bash
# Builds build/Spillbook.app, universal and ad-hoc signed.
source "$(dirname "$0")/common.sh"

app="build/$APP_NAME.app"
make_bundle "$app"

iconset="build/$APP_NAME.iconset"
rm -rf "$iconset"
mkdir -p "$iconset"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" brand/icon-1024.png --out "$iconset/icon_${size}x${size}.png" >/dev/null
    sips -z "$((2 * size))" "$((2 * size))" brand/icon-1024.png --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$iconset" -o "$app/Contents/Resources/$APP_NAME.icns"

compile "$app/Contents/MacOS/$APP_NAME" Sources/*.swift
codesign --force --sign - "$app"
echo "Built $app"
