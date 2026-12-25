"""Makes the website's sounds and pictures from the app's own files.

Needs ffmpeg and cwebp. Run from anywhere: python3 tools/docs/make_assets.py
Each keyboard becomes one small script holding its recordings, so the site
also works when it is opened straight from a folder.
"""
import base64
import json
import subprocess
from pathlib import Path

from slash_items import slug

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "docs/assets"
CREDITS = """\
Fourteen packs: recordings, by Thomas Lai (kbsim, MIT) except Cherry KC 1000 (OpenGameArt, CC0).
Terminal: keyclick generated from the DEC VT220 manual, by Hog Bay Software (MIT).
Converted to mp3 for this website.

"""


def mp3_as_base64(recording):
    command = ["ffmpeg", "-v", "error", "-i", str(recording), "-ac", "1", "-ar", "44100",
               "-b:a", "96k", "-f", "mp3", "-"]
    return base64.b64encode(subprocess.run(command, capture_output=True, check=True).stdout).decode()


def keyboard_script(folder):
    """A script that adds one keyboard's recordings to window.SPILL_PACKS, where site.js looks for them."""
    events = json.loads((folder / "config.json").read_text())["sounds"]
    files = sorted({file for phases in events.values() for names in phases.values() for file in names})
    pack = {"events": events, "files": {file: mp3_as_base64(folder / file) for file in files}}
    packed = json.dumps(pack, separators=(",", ":"))
    return f"(window.SPILL_PACKS=window.SPILL_PACKS||{{}})[{json.dumps(folder.name)}]={packed};"


def make_sounds():
    out = ASSETS / "sounds"
    out.mkdir(parents=True, exist_ok=True)
    for config in sorted((ROOT / "Sounds").glob("*/config.json")):
        keyboard = config.parent
        if keyboard.name != "Mouse":
            (out / f"{slug(keyboard.name)}.js").write_text(keyboard_script(keyboard))
    notices = (ROOT / "THIRD-PARTY-NOTICES.md").read_text()
    licence = notices[notices.index("## MIT licence (kbsim"):]
    (out / "CREDITS.txt").write_text(CREDITS + licence)


def make_pictures():
    out = ASSETS / "img"
    out.mkdir(parents=True, exist_ok=True)
    for screen in sorted((ROOT / "media/screens").glob("*.png")):
        subprocess.run(["cwebp", "-quiet", "-q", "86", "-resize", "1800", "0", str(screen),
                        "-o", str(out / f"{screen.stem}.webp")], check=True)


if __name__ == "__main__":
    make_sounds()
    make_pictures()
