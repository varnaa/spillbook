#!/bin/bash
# Records the films and screenshots into media/ from the real app, off screen.
# Needs ffmpeg, rsvg-convert, and Python 3 with numpy and Pillow.
source "$(dirname "$0")/../../scripts/common.sh"
root="$PWD"
work="$root/build/film"
app="$work/Recorder.app"
rm -rf "$work"
mkdir -p "$work" media/screens
python3 tools/film/prepare.py "$work/sources"
make_bundle "$app"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier local.spillbook.recorder" "$app/Contents/Info.plist"
swiftc -O "$work"/sources/*.swift -o "$app/Contents/MacOS/$APP_NAME"
rsvg-convert -w 2400 brand/logo-on-dark.svg -o "$work/logo.png"

cd "$work"
tool="$root/tools/film"
export PYTHONDONTWRITEBYTECODE=1
record() {
    rm -rf "data-$2"
    mkdir "data-$2"
    SPILLBOOK_DATA_DIR="$work/data-$2" "$app/Contents/MacOS/$APP_NAME" "$1" "$2" "$root/brand/icon-1024.png"
}
python3 "$tool/screenshots.py"
record shots.json shots
python3 "$tool/finish.py"
python3 "$tool/films.py"
for film in demo demo-square walkthrough; do
    record "$film.ops.json" "$film"
done
pids=()
for film in demo demo-square walkthrough; do
    python3 "$tool/render.py" "$film" &
    pids+=($!)
done
for pid in "${pids[@]}"; do wait "$pid"; done
ffmpeg -v error -y -i "$root/media/demo.mp4" -vf "fps=20,scale=1000:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=96:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" -loop 0 "$root/media/demo.gif"
python3 "$tool/verify.py"
mkdir clips && cd clips
python3 "$tool/clips.py" script
mkdir data
SPILLBOOK_DATA_DIR="$PWD/data" "$app/Contents/MacOS/$APP_NAME" clips.json out "$root/brand/icon-1024.png"
python3 "$tool/clips.py" finish
