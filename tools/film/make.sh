#!/bin/bash
# Records the films, clips and pictures for media/ and the website from the real app, off screen.
# Needs ffmpeg, rsvg-convert, and Python 3 with numpy and Pillow.
source "$(dirname "$0")/../../scripts/common.sh"
export PYTHONDONTWRITEBYTECODE=1
root="$PWD"
tool="$root/tools/film"
work="$root/build/film"
app="$work/Recorder.app"
films=(demo demo-square walkthrough)
gif_filter="fps=20,scale=1000:-1:flags=lanczos,split[a][b]"
gif_filter+=";[a]palettegen=max_colors=96:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle"

# record STEPS OUTPUT plays a list of steps in the app, which draws its pictures into OUTPUT.
# Each call gets an empty folder for its pages, so real ones are never touched.
record() {
    local data="$PWD/data-$(basename "$1" .json)"
    rm -rf "$data"
    mkdir "$data"
    SPILLBOOK_DATA_DIR="$data" "$app/Contents/MacOS/$APP_NAME" "$1" "$2" "$root/brand/icon-1024.png"
}

# wait_for PID... stops the script when any of the jobs failed.
wait_for() {
    local pid
    for pid in "$@"; do wait "$pid"; done
}

rm -rf "$work"
mkdir -p "$work" media/screens
python3 "$tool/prepare.py" "$work/sources"
make_bundle "$app"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier local.spillbook.recorder" "$app/Contents/Info.plist"
swiftc -O "$work"/sources/*.swift -o "$app/Contents/MacOS/$APP_NAME"
rsvg-convert -w 2400 brand/logo-on-dark.svg -o "$work/logo.png"
cd "$work"

python3 "$tool/screenshots.py"
record shots.json shots
python3 "$tool/finish.py"

python3 "$tool/films.py"
for film in "${films[@]}"; do
    record "$film.ops.json" "$film"
done
jobs=()
for film in "${films[@]}"; do
    python3 "$tool/render.py" "$film" &
    jobs+=($!)
done
wait_for "${jobs[@]}"
ffmpeg -v error -y -i "$root/media/demo.mp4" -vf "$gif_filter" -loop 0 "$root/media/demo.gif"
python3 "$tool/verify.py"

# Smaller copies for the website.
for film in demo walkthrough; do
    ffmpeg -v error -y -i "$root/media/$film.mp4" -c:v libx264 -preset slow -crf 23 -c:a aac -b:a 128k \
        -movflags +faststart "$root/docs/assets/$film.mp4"
done

mkdir clips
cd clips
python3 "$tool/clips.py" script
jobs=()
for part in a b c; do
    record "clips-$part.json" out &
    jobs+=($!)
done
wait_for "${jobs[@]}"
python3 "$tool/clips.py" finish

mkdir ../slash
cd ../slash
python3 "$tool/slash.py" script
record slash.json out
python3 "$tool/slash.py" finish
