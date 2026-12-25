"""Makes the website's sounds and pictures from the app's own files.

Needs ffmpeg and cwebp. Run from anywhere: python3 tools/docs/make_assets.py
Each keyboard becomes one small script holding its recordings, so the site
also works when it is opened straight from a folder.
"""
import base64, json, pathlib, re, subprocess

ROOT = pathlib.Path(__file__).resolve().parents[2]
ASSETS = ROOT / "docs" / "assets"


def slug(name):
    return re.sub(r"[^a-z0-9]+", "-", name.lower())


def mp3(path):
    out = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", "44100",
                          "-b:a", "80k", "-f", "mp3", "-"], capture_output=True, check=True).stdout
    return base64.b64encode(out).decode()


def sounds():
    folder = ASSETS / "sounds"
    folder.mkdir(parents=True, exist_ok=True)
    for config in sorted((ROOT / "Sounds").glob("*/config.json")):
        name = config.parent.name
        if name == "Mouse":
            continue
        events = json.loads(config.read_text())["sounds"]
        files = sorted({f for phases in events.values() for names in phases.values() for f in names})
        pack = {"events": events, "files": {f: mp3(config.parent / f) for f in files}}
        (folder / f"{slug(name)}.js").write_text(
            f"(window.SPILL_PACKS=window.SPILL_PACKS||{{}})[{json.dumps(name)}]={json.dumps(pack, separators=(',', ':'))};")
    notices = (ROOT / "THIRD-PARTY-NOTICES.md").read_text()
    licence = notices[notices.index("## MIT licence (kbsim"):]
    (folder / "CREDITS.txt").write_text(
        "Fourteen packs: recordings, by Thomas Lai (kbsim, MIT) except Cherry KC 1000 (OpenGameArt, CC0).\n"
        "Terminal: keyclick generated from the DEC VT220 manual, by Hog Bay Software (MIT).\n"
        "Converted to mp3 for this website.\n\n" + licence)


def pictures():
    folder = ASSETS / "img"
    folder.mkdir(parents=True, exist_ok=True)
    for png in sorted((ROOT / "media" / "screens").glob("*.png")):
        subprocess.run(["cwebp", "-quiet", "-q", "86", "-resize", "1800", "0", str(png),
                        "-o", str(folder / f"{png.stem}.webp")], check=True)


if __name__ == "__main__":
    sounds()
    pictures()
