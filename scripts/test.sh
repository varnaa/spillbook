#!/bin/bash
# Compiles the app sources with the tests and runs them, without showing a window or making a sound.
source "$(dirname "$0")/common.sh"

# A bundle of its own, so the tests find the sounds and never use the app's settings.
app="build/tests/${APP_NAME}Tests.app"
make_bundle "$app"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.varnaa.${APP_NAME}.tests" \
    -c "Set :CFBundleExecutable ${APP_NAME}Tests" "$app/Contents/Info.plist"

sources=()
for file in Sources/*.swift; do
    [[ "$file" == Sources/main.swift ]] || sources+=("$file")
done
swiftc -target "$(uname -m)-apple-macosx$MINIMUM_MACOS" "${sources[@]}" Tests/*.swift \
    -o "$app/Contents/MacOS/${APP_NAME}Tests"
"$app/Contents/MacOS/${APP_NAME}Tests" -ApplePersistenceIgnoreState YES
