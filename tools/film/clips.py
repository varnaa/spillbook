"""Short silent clips of each font, theme and menu feature, recorded from the real app.

Run in build/film/clips with Recorder.app built as in make.sh:
    clips.py script     writes clips.json for the recorder, which draws into out/
    clips.py finish     writes docs/assets/clips/*.mp4 with posters, and media/*.gif
"""
import json, re, subprocess, sys
from pathlib import Path
from words import WAY, PLACE, STORY, CHOOSE

ROOT = Path(__file__).resolve().parents[2]
DUMP, LOUD = "Just dump your thoughts and move on.", "When it gets loud, come back."
SOOTHE, BRAINS = "Soothe yourself with the sounds of typing.", "Spill your brains out."
W, H = 900.0, 480.0
OPS, CLIPS = [], {}


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def op(name, **k):
    OPS.append(dict(op=name, **k))


class Clip:
    """A page in the app, and the pictures taken of it with how long each stays."""
    def __init__(self, name, theme, title, size=44, w=W, h=H, zoom=None):
        self.name, self.zoom = name, zoom
        self.shots = CLIPS[name] = []
        op("win", w=w, h=h); op("theme", s=theme); op("size", v=size); op("new", s=title)
        op("focus", s="body"); op("header", on=False)

    def snap(self, seconds, **overlay):
        file = f"{self.name}-{len(self.shots):03d}.png"
        op("header", on=False); op("snap", s=file)
        self.shots.append(dict(file=file, seconds=seconds, zoom=self.zoom, **overlay))
        return self

    def type(self, text, gap=.055, hold=.5):
        for c in text:
            op("key", s=c); self.snap(gap * (1.7 if c in ",." else 1))
        self.shots[-1]["seconds"] += hold
        return self

    def pick(self, choice, menu=None, hold=.9, at=None):
        if at: op("caret", s=at)
        op("pick", s=choice, **({"in": menu} if menu else {})); op("end")
        return self.snap(hold)

    def highlight(self, line, ink, hold=.45):
        for n in range(3, len(line) + 3, 3):
            op("select", s=line[:n]); op("pick", s=ink, **{"in": "Highlighter"}); op("end"); self.snap(.04)
        self.shots[-1]["seconds"] += hold
        return self


FONTS = [("American Typewriter", "Vintage Ribbon", WAY + " " + CHOOSE), ("Georgia", "Ivory Paper", CHOOSE + " " + WAY), ("Baskerville", "Rose Letter", PLACE + " to tell my story when it's said and done."),
         ("Courier", "Blue Carbon", DUMP), ("Menlo", "Green Terminal", BRAINS + " " + WAY), ("Palatino", "Midnight Press", SOOTHE), ("Helvetica Neue", "Moonlight", LOUD + " " + SOOTHE)]


def fonts():
    for font, theme, text in FONTS:
        c = Clip("font-" + slug(font), theme, font, 64)
        op("pick", s=font, **{"in": "Font"}); c.snap(.35).type(text, hold=1.3)


def themes():
    Clip("theme-green-terminal", "Green Terminal", "Loud", 50).snap(.3).type(LOUD + "\n" + BRAINS, hold=1.3)
    Clip("theme-amber-terminal", "Amber Terminal", "Brains out", 62).snap(.3).type(DUMP, hold=.5).pick("Stars    · ✦ ·", "Title Divider", 1.3)
    Clip("theme-moonlight", "Moonlight", "One day", 50).snap(.3).type(WAY, hold=.4).pick("Celestial", "Chapter Ornament", .6).type("\n" + PLACE, hold=1.2)
    Clip("theme-ivory-paper", "Ivory Paper", "My life", 60).snap(.3).type(CHOOSE, hold=.4).pick("Gold", "Illuminated Initial", .6).highlight("choose my life", "Honey", 1.2)
    Clip("theme-vintage-ribbon", "Vintage Ribbon", "My story", 46).snap(.3).type(PLACE + " " + STORY, .05, hold=.4).pick("Victorian", "Chapter Ornament", .6).pick("Ruby", "Illuminated Initial", 1.4)
    Clip("theme-blue-carbon", "Blue Carbon", "Dear me", 52).snap(.3).type(SOOTHE + "\n\nVarnaa", hold=.4).pick("Cursive Paragraph", "Signature", 1.5, at="Varnaa")
    Clip("theme-rose-letter", "Rose Letter", "Someday", 52).snap(.3).type(WAY + "\n" + PLACE, hold=.4).pick("Centered", "Poetry", .7).pick("Floral    ❧ ─ ❧", "Title Divider", 1.3)
    Clip("theme-midnight-press", "Midnight Press", "Chapter One", 60).snap(.3).type(CHOOSE, hold=.4).pick("Botanical", "Chapter Ornament", .6).pick("Gold", "Illuminated Initial", 1.4)


def features():
    c = Clip("highlighters", "Ivory Paper", "Keep these", 42)
    op("text", s="\n".join([WAY, DUMP, LOUD, BRAINS])); op("end"); c.snap(.5)
    for line, ink in ((WAY, "Honey"), (DUMP, "Rose"), (LOUD, "Lagoon"), (BRAINS, "Lavender")): c.highlight(line, ink, .3)
    c.shots[-1]["seconds"] += 1

    c = Clip("dividers", "Rose Letter", "Someday", 28, zoom=[.27, .06, .73, .52])
    op("text", s=WAY); op("pick", s="Centered", **{"in": "Poetry"}); op("end"); c.snap(.5)
    for d in ("Fleuron    ── ❦ ──", "Diamond    ── ◇ ──", "Floral    ❧ ─ ❧", "Stars    · ✦ ·"): c.pick(d, "Title Divider", .9)

    c = Clip("ornaments", "Midnight Press", "Chapter One", 28, zoom=[.27, .06, .73, .52])
    op("text", s=BRAINS); op("pick", s="Centered", **{"in": "Poetry"}); op("end"); c.snap(.5)
    for d in ("Botanical", "Celestial", "Victorian"): c.pick(d, "Chapter Ornament", 1.0)

    c = Clip("big-letters", "Vintage Ribbon", "My life", 66)
    c.type(CHOOSE, hold=.4)
    for d in ("Standard", "Gold", "Ruby"):
        if d == "Standard": op("initial")
        c.pick(d, "Illuminated Initial", 1.0)

    c = Clip("quotes", "Moonlight", "Spill", 40)
    op("pick", s="Typewriter Pull Quote"); c.snap(.7).type(BRAINS, hold=.4); op("end"); c.type("\n", hold=.2)
    c.pick("Ornamental Rule", None, .7).pick("Floral Rule", None, .7).pick("Double Rule", None, 1.5)

    c = Clip("poetry", "Rose Letter", "Someday", 40)
    c.type("\n".join([WAY, PLACE, CHOOSE]), .045, .4).pick("Centered", "Poetry", 1.5)

    c = Clip("signature", "Blue Carbon", "Dear me", 44)
    c.type(DUMP + "\n\nVarnaa", hold=.5).pick("Cursive Paragraph", "Signature", 1.7, at="Varnaa")

    c = Clip("stuck", "Ivory Paper", "Stuck", 40)
    op("text", s="\n".join([WAY, PLACE, STORY])); op("end"); c.snap(.7)
    for tool in ("Echoes", "Rhythm"):
        op("tool", s=tool); c.snap(1.7, sheet=f"sheet-{tool}.png")

    # The menu itself: / opens it, the arrow walks down, a submenu opens, a line turns gold.
    c = Clip("menu", "Midnight Press", "My life", 42, 1000.0, 520.0)
    c.type(BRAINS, hold=.3)
    op("drawmenu", s="menu-root-.png", open="")
    c.snap(.5, menu="menu-root-.png")
    walk = ["Highlighter", "Typing Feel", "Writing Room", "Title Divider", "Font", "Paper Texture", "Illuminated Initial"]
    for name in walk:
        op("drawmenu", s=f"menu-root-{slug(name)}.png", open=name); c.snap(.16, menu=f"menu-root-{slug(name)}.png", row=name)
    for name in ("Standard", "Gold"):
        op("drawmenu", s=f"menu-sub-{slug(name)}.png", open=name, **{"in": "Illuminated Initial"})
        c.snap(.4, menu="menu-root-illuminated-initial.png", sub=f"menu-sub-{slug(name)}.png")
    op("initial"); c.pick("Gold", "Illuminated Initial", 1.0)
    for name in ("Poetry", "Signature", "Chapter Ornament"):
        op("drawmenu", s=f"menu-root-{slug(name)}.png", open=name); c.snap(.22, menu=f"menu-root-{slug(name)}.png")
    for name in ("Botanical", "Celestial", "Victorian"):
        op("drawmenu", s=f"menu-sub-{slug(name)}.png", open=name, **{"in": "Chapter Ornament"})
        c.snap(.3, menu="menu-root-chapter-ornament.png", sub=f"menu-sub-{slug(name)}.png")
    c.pick("Victorian", "Chapter Ornament", .8).highlight(BRAINS, "Honey", 1.6)


def script():
    op("scale", v=2.0); op("center", on=False)
    fonts(); themes(); features()
    json.dump(OPS, open("clips.json", "w")); json.dump(CLIPS, open("shots.json", "w"))


def picture(shot):
    """One finished frame: the window with its buttons, and the menu or sheet that was open."""
    from PIL import Image, ImageDraw, ImageFilter
    from frame import lights, mask
    im = Image.open(Path("out") / shot["file"]).convert("RGB"); lights(im, 2)

    def place(top, x, y, r):
        shade = Image.new("L", im.size, 0); shade.paste(mask(*top.size, r), (x, y + 10))
        im.paste((0, 0, 0), mask=shade.filter(ImageFilter.GaussianBlur(18)).point(lambda v: v // 2))
        im.paste(top, (x, y), mask(*top.size, r))
    if shot["zoom"]:
        a, b, c, d = shot["zoom"]
        im = im.resize(im.size, Image.LANCZOS, box=(a * im.width, b * im.height, c * im.width, d * im.height))
    if "menu" in shot:
        root = Image.open(Path("out") / shot["menu"]).convert("RGB")
        x, y = im.width - root.width - 330, (im.height - root.height) // 2
        place(root, x, y, 16)
        if "sub" in shot:
            sub = Image.open(Path("out") / shot["sub"]).convert("RGB")
            place(sub, x + root.width - 8, min(y + (12 if "ornament" not in shot["menu"] else 16) * 48, im.height - sub.height - 30), 16)
    if "sheet" in shot:
        s = Image.open(Path("out") / shot["sheet"]).convert("RGBA")
        s = Image.alpha_composite(Image.new("RGBA", s.size, (246, 246, 246, 255)), s).convert("RGB")
        k = min(1, (im.height - 60) / s.height); s = s.resize((round(s.width * k), round(s.height * k)), Image.LANCZOS)
        im = Image.blend(im, Image.new("RGB", im.size, (0, 0, 0)), .25)
        place(s, (im.width - s.width) // 2, (im.height - s.height) // 2, 30)
    return im


def finish():
    from multiprocessing import Pool
    clips = json.load(open("shots.json")); done = Path("done"); done.mkdir(exist_ok=True)
    with Pool(4) as pool:
        pool.map(encode, clips.items(), 1)
    groups = {"fonts": ["font-" + slug(f[0]) for f in FONTS], "themes": [c for c in clips if c.startswith("theme-")], "slash-menu": ["menu"],
              "features": ["highlighters", "ornaments", "big-letters", "dividers", "quotes", "signature"]}
    for name, parts in groups.items():
        Path(f"{name}.txt").write_text("".join(f"file '{(ROOT / 'docs/assets/clips' / p).as_posix()}.mp4'\n" for p in parts))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"{name}.txt", "-vf",
                        "fps=14,scale=880:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle",
                        "-loop", "0", str(ROOT / f"media/{name}.gif")], check=True)


def encode(item):
    name, shots = item
    out = ROOT / "docs/assets/clips"; out.mkdir(parents=True, exist_ok=True)
    listing = []
    for n, shot in enumerate(shots):
        file = Path("done") / f"{name}-{n:03d}.png"; picture(shot).save(file, compress_level=1)
        listing.append(f"file '{file.resolve()}'\nduration {shot['seconds']:.3f}\n")
    Path(f"{name}.txt").write_text("".join(listing) + f"file '{file.resolve()}'\n")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"{name}.txt", "-vf",
                    "fps=30,scale=1280:-2:flags=lanczos:out_color_matrix=bt709:out_range=tv,format=yuv420p", "-c:v", "libx264", "-preset", "medium", "-crf", "21",
                    "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-movflags", "+faststart", str(out / f"{name}.mp4")], check=True)
    picture(shots[-1]).resize((1280, round(1280 * picture(shots[-1]).height / picture(shots[-1]).width))).save(out / f"{name}.webp", quality=82)


if __name__ == "__main__":
    {"script": script, "finish": finish}[sys.argv[1]]()
