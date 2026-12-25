"""Records a picture of every choice in the slash menu by choosing it in the real app, off screen.

Run in a folder of its own, with Recorder.app built as in make.sh:
    slash.py script     writes slash.json for the recorder, which draws into out/
    slash.py finish     writes docs/assets/img/slash/ and media/screens/slash-menu.png
The sample words are in words.py.
"""
import json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools/docs"), str(Path(__file__).parent)]
from slash_items import GROUPS, picture
from words import WAY, PLACE, STORY, CHOOSE

W, H = 560, 350
# submenu: theme, text size, text, the words the cursor goes to
SCENES = {
    None: ("Ivory Paper", 27, WAY + "\n" + CHOOSE, CHOOSE),
    "Highlighter": ("Ivory Paper", 27, WAY + "\n" + PLACE, WAY),
    "Typing Feel": ("Moonlight", 27, "", None),
    "Writing Room": ("Rose Letter", 25, "\n".join([WAY, PLACE, STORY, CHOOSE]), None),
    "Title Divider": ("Vintage Ribbon", 26, CHOOSE, None),
    "Font": ("Moonlight", 27, WAY + "\n" + CHOOSE, None),
    "Paper Texture": ("Ivory Paper", 27, WAY, None),
    "Illuminated Initial": ("Ivory Paper", 29, CHOOSE, CHOOSE),
    "Poetry": ("Rose Letter", 25, WAY + "\n" + PLACE, None),
    "Signature": ("Blue Carbon", 25, WAY + "\n\n" + CHOOSE, CHOOSE),
    "Chapter Ornament": ("Midnight Press", 26, CHOOSE, None),
}
MOTIFS = {"Fleuron": "── ❦ ──", "Diamond": "── ◇ ──", "Floral": "❧ ─ ❧", "Stars": "· ✦ ·"}


def script():
    ops = []
    op = lambda name, **k: ops.append(dict(op=name, **k))
    op("scale", v=2.0); op("win", w=float(W), h=float(H)); op("center", on=False)
    op("new", s="Untitled"); op("focus", s="body"); op("menu")
    clock = 0.0
    for _, app, choices in GROUPS:
        theme, size, text, at = SCENES[app]
        where = {"in": app} if app else {}
        # Paper grain is faint, so its page is small and shows larger.
        near = app == "Paper Texture"
        op("scale", v=4.0 if near else 2.0); op("win", w=500.0 if near else float(W), h=320.0 if near else float(H))
        for choice in choices:
            name = picture(app, choice) + ".png"
            op("theme", s=theme); op("size", v=size); op("new", s="Untitled"); op("focus", s="body")
            if app == "Typing Feel":    # the volumes the app plays, slow keys then fast ones
                op("pick", s=choice, **where); clock += 60
                for i in range(26):
                    clock += 0.42 if i < 8 else 0.075
                    op("soundkey", s="a", t=clock)
                continue
            op("text", s=WAY if choice == "Time Capsule" else text)
            if at: op("caret", s=at)
            if app == "Highlighter":
                op("select", s=at)
                if choice == "Remove Highlight": op("pick", s="Honey", **where); op("select", s=at)
            if app == "Illuminated Initial": op("initial")
            if choice == "Time Capsule": op("text", s="\n")
            if choice in MOTIFS and app == "Title Divider": choice += "    " + MOTIFS[choice]
            if choice != "Read Aloud / Stop": op("pick", s=choice, **where)     # that one would speak out loud
            if app not in (None, "Highlighter"): op("end")
            op("scrolltop", v=0.0); op("header", on=False); op("snap", s=name)
    # the wide picture: the open menu with one submenu
    op("theme", s="Ivory Paper"); op("size", v=24); op("new", s="Untitled"); op("focus", s="body")
    op("scale", v=2.0)
    op("drawmenu", s="menu-root.png", open="Chapter Ornament")
    op("drawmenu", s="menu-sub.png", **{"in": "Chapter Ornament", "open": "Victorian"})
    json.dump(ops, open("slash.json", "w"))


def finish():
    from PIL import Image, ImageDraw, ImageFilter
    from frame import lights, mask
    shots, out = Path("out"), ROOT / "docs/assets/img/slash"
    out.mkdir(parents=True, exist_ok=True)
    log = json.loads((shots / "log.json").read_text())
    plays = [x["volume"] for x in log["sounds"] if x["phase"] == "down"]
    feels = dict(zip(("Natural", "Original"), (plays[-52:-26], plays[-26:])))

    def window(name, scale=2):
        im = Image.open(shots / name).convert("RGB")
        lights(im, scale)
        return im

    def volumes(levels):     # one bar for each key, as loud as the app played it
        im = Image.new("RGB", (W * 2, H * 2), (13, 21, 32)); d = ImageDraw.Draw(im); top = max(max(v) for v in feels.values())
        for i, v in enumerate(levels):
            x = 105 + i * 35; h = 480 * v / top
            d.rounded_rectangle((x, 590 - h, x + 23, 590), 5, fill=(206, 231, 253))
        lights(im, 2)
        return im

    for _, app, choices in GROUPS:
        for choice in choices:
            name = picture(app, choice)
            im = volumes(feels[choice]) if app == "Typing Feel" else window(name + ".png", 4 if app == "Paper Texture" else 2)
            if app == "Paper Texture": im = im.crop((0, 0, 2000, 1249))
            if app == "Paper Texture" and Image.open(shots / (name + ".png")).width < 2000: raise SystemExit(f"{name} is too narrow")
            sheet = shots / f"sheet-{choice}.png"
            if app == "Writing Room" and sheet.exists():
                # The recorder leaves the sheet's own backing clear, so put the light one behind it.
                s = Image.open(sheet).convert("RGBA"); s = Image.alpha_composite(Image.new("RGBA", s.size, (246, 246, 246, 255)), s).convert("RGB"); k = min(2 / 3, (H * 2 - 50) / s.height)
                s = s.resize((round(s.width * k), round(s.height * k)), Image.LANCZOS)
                im = Image.blend(im, Image.new("RGB", im.size, (0, 0, 0)), .25)
                im.paste(s, ((im.width - s.width) // 2, (im.height - s.height) // 2), mask(s.width, s.height, 24))
            im.resize((900, 562), Image.LANCZOS).save(out / f"{name}.webp", quality=92 if app == "Paper Texture" else 74, method=6)

    # the README picture: the menu and its submenu, beside the results
    board = Image.new("RGB", (2000, 1346), (42, 11, 102))
    def place(im, x, y, r, wide=None):
        if wide: im = im.resize((wide, round(im.height * wide / im.width)), Image.LANCZOS)
        shade = Image.new("L", board.size, 0); shade.paste(mask(*im.size, r), (x, y + 14))
        board.paste((0, 0, 0), mask=shade.filter(ImageFilter.GaussianBlur(22)))
        ImageDraw.Draw(board).rounded_rectangle((x - 2, y - 2, x + im.width + 1, y + im.height + 1), r + 2, outline=(138, 75, 224), width=2)
        board.paste(im, (x, y), mask(*im.size, r))
    root, sub = (Image.open(shots / f).convert("RGB") for f in ("menu-root.png", "menu-sub.png"))
    menu_y = (board.height - round(root.height * 1.36)) // 2
    place(root, 60, menu_y, 18, round(root.width * 1.36))
    picks = [("Chapter Ornament", "Victorian"), ("Highlighter", "Honey"), (None, "Floral Rule"),
             ("Illuminated Initial", "Gold"), ("Writing Room", "Rhythm"), ("Signature", "Cursive Paragraph")]
    left = 60 + round(root.width * 1.36) + 60; gap = 40; wide = (board.width - left - 60 - gap) // 2; tall = round(wide * 562 / 900)
    top = (board.height - tall * 3 - 2 * 30) // 2
    for i, (app, choice) in enumerate(picks):
        place(Image.open(out / f"{picture(app, choice)}.webp").convert("RGB"), left + i % 2 * (wide + gap), top + i // 2 * (tall + 30), 16, wide)
    board.save(ROOT / "media/screens/slash-menu.png", optimize=True)


if __name__ == "__main__":
    {"script": script, "finish": finish}[sys.argv[1]]()
