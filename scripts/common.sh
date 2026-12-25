# Shared by the scripts: strict mode, the repository root and the build settings.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
APP_NAME=Spillbook
MINIMUM_MACOS=11.0
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)"

# compile OUTPUT SOURCE... builds one binary for Apple silicon and Intel.
compile() {
    local output="$1" arch slices=()
    shift
    for arch in arm64 x86_64; do
        swiftc -O -target "$arch-apple-macosx$MINIMUM_MACOS" "$@" -o "$output.$arch"
        slices+=("$output.$arch")
    done
    lipo -create "${slices[@]}" -output "$output"
    rm "${slices[@]}"
}

# make_bundle APP creates an empty app bundle holding the property list, sounds and planets.
make_bundle() {
    rm -rf "$1"
    mkdir -p "$1/Contents/MacOS" "$1/Contents/Resources"
    cp Info.plist "$1/Contents/"
    cp -R Sounds "$1/Contents/Resources/Sounds"
    cp -R Planets "$1/Contents/Resources/Planets"
}
