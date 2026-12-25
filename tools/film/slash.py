"""Records a picture of every choice in the slash menu by choosing it in the real app, off screen.

Run in a folder of its own, with Recorder.app built as in make.sh:
    slash.py script     writes slash.json for the recorder, which draws into out/
    slash.py finish     writes docs/assets/img/slash/ and media/screens/slash-menu.png
"""
import json
import sys
from pathlib import Path
from typing import NamedTuple

from PIL import Image, ImageDraw

from frame import cast_shadow, colour_window_buttons, dimmed, open_sheet, rounded_mask
from recording import Recording
from words import CHOOSE, INKS, PLACE, STORY, WAY

ROOT = Path(__file__).resolve().parents[2]
sys.path.append(str(ROOT / "tools/docs"))
from slash_items import GROUPS, picture_name  # noqa: E402

RECORDED = Path("out")
PICTURES = ROOT / "docs/assets/img/slash"
WINDOW = (560, 350)
# Paper grain is faint, so its page is small and shows larger.
PAPER_WINDOW, PAPER_SCALE = (500, 320), 4
PAPER_CROP = (2000, 1249)
PICTURE_SIZE = (900, 562)
TALLEST_SHEET = 650


class Scene(NamedTuple):
    """The page a submenu's choices are shown on, and the words the cursor goes to first."""
    theme: str
    size: int
    text: str
    cursor_at: str | None = None


SCENES = {
    None: Scene("Ivory Paper", 27, f"{WAY}\n{CHOOSE}", CHOOSE),
    "Highlighter": Scene("Ivory Paper", 27, f"{WAY}\n{PLACE}", WAY),
    "Read One Colour": Scene("Ivory Paper", 27, f"{WAY}\n{PLACE}"),
    "Pocket": Scene("Shani (Saturn)", 25, PLACE),
    "Planet": Scene("Moonlight", 25, WAY),
    "Typing Feel": Scene("Moonlight", 27, ""),
    "Writing Room": Scene("Rose Letter", 25, "\n".join([WAY, PLACE, STORY, CHOOSE])),
    "Title Divider": Scene("Vintage Ribbon", 26, CHOOSE),
    "Font": Scene("Moonlight", 27, f"{WAY}\n{CHOOSE}"),
    "Paper Texture": Scene("Ivory Paper", 27, WAY),
    "Illuminated Initial": Scene("Ivory Paper", 29, CHOOSE, CHOOSE),
    "Poetry": Scene("Rose Letter", 25, f"{WAY}\n{PLACE}"),
    "Signature": Scene("Blue Carbon", 25, f"{WAY}\n\n{CHOOSE}", CHOOSE),
    "Chapter Ornament": Scene("Midnight Press", 26, CHOOSE),
}
# The menu shows each divider's ornament after its name.
DIVIDER_ORNAMENTS = {"Fleuron": "── ❦ ──", "Diamond": "── ◇ ──", "Floral": "❧ ─ ❧", "Stars": "· ✦ ·",
                     "Orbit": "─ · ◯ · ─", "Crescents": "☾ ── ☽"}
# Typing Feel is shown as the volumes the app plays: slow keys, then fast ones.
SLOW_KEYS, FAST_KEYS = 8, 18
KEYS_PER_FEEL = SLOW_KEYS + FAST_KEYS
SLOW_GAP, FAST_GAP = 0.42, 0.075


# The steps for the recorder.

def start_page(app, theme, size):
    app.do("theme", s=theme)
    app.do("size", v=size)
    app.new_page()


def record_typing_feels(app, feels):
    scene = SCENES["Typing Feel"]
    clock = 0.0
    for feel in feels:
        start_page(app, scene.theme, scene.size)
        app.pick(feel, "Typing Feel")
        clock += 60  # long enough for the app to forget the speed of the last feel
        for gap in [SLOW_GAP] * SLOW_KEYS + [FAST_GAP] * FAST_KEYS:
            clock += gap
            app.do("soundkey", s="a", t=clock)


def choose(app, submenu, choice):
    """Makes the choice as a person would, with whatever has to be on the page first."""
    if submenu == "Read One Colour" and choice in INKS:
        for line in (WAY, PLACE):
            app.do("select", s=line)
            app.do("mark", v=INKS[choice])
        app.do("end")
        app.do("ink", v=INKS[choice], s=f"sheet-{choice}.png")
        return
    if choice == "Read Aloud / Stop":  # it would speak out loud
        return
    if submenu == "Highlighter":
        app.do("select", s=SCENES[submenu].cursor_at)
        if choice == "Remove Highlight":
            app.pick("Honey", submenu)
            app.do("select", s=SCENES[submenu].cursor_at)
    elif submenu == "Illuminated Initial":
        app.do("initial")
    elif choice == "Time Capsule":
        app.do("text", s="\n")
    elif submenu == "Title Divider" and choice in DIVIDER_ORNAMENTS:
        choice += "    " + DIVIDER_ORNAMENTS[choice]
    app.pick(choice, submenu)


def record_choice(app, submenu, choice):
    scene = SCENES[submenu]
    start_page(app, scene.theme, scene.size)
    app.do("text", s=WAY if choice == "Time Capsule" else scene.text)
    if scene.cursor_at:
        app.do("caret", s=scene.cursor_at)
    choose(app, submenu, choice)
    if submenu not in (None, "Highlighter", "Pocket"):
        app.do("end")
    app.do("scrolltop", v=0.0)
    app.do("header", on=False)
    app.do("snap", s=picture_name(submenu, choice) + ".png")


def write_script():
    app = Recording()
    app.do("scale", v=2.0)
    app.window(*WINDOW)
    app.do("center", on=False)
    app.new_page()
    app.do("menu")
    for submenu, choices in GROUPS:
        is_paper = submenu == "Paper Texture"
        app.do("scale", v=float(PAPER_SCALE if is_paper else 2))
        app.window(*(PAPER_WINDOW if is_paper else WINDOW))
        if submenu == "Typing Feel":
            record_typing_feels(app, choices)
            continue
        for choice in choices:
            record_choice(app, submenu, choice)
    # The open menu with one submenu, for the README picture.
    start_page(app, "Ivory Paper", 24)
    app.do("scale", v=2.0)
    app.do("drawmenu", s="menu-root.png", open="Chapter Ornament")
    app.do("drawmenu", s="menu-sub.png", **{"in": "Chapter Ornament", "open": "Victorian"})
    app.save("slash.json")


# The pictures.

def recorded_window(name, scale=2):
    window = Image.open(RECORDED / f"{name}.png").convert("RGB")
    colour_window_buttons(window, scale)
    return window


def paper_picture(name):
    window = recorded_window(name, PAPER_SCALE)
    if window.width < PAPER_CROP[0]:
        raise SystemExit(f"{name} is too narrow")
    return window.crop((0, 0, *PAPER_CROP))


def volume_picture(volumes, loudest):
    """One bar for each key, as loud as the app played it."""
    left, floor, tallest, step, width = 105, 590, 480, 35, 23
    picture = Image.new("RGB", (WINDOW[0] * 2, WINDOW[1] * 2), (13, 21, 32))
    pen = ImageDraw.Draw(picture)
    for index, volume in enumerate(volumes):
        x = left + index * step
        pen.rounded_rectangle((x, floor - tallest * volume / loudest, x + width, floor), 5, fill=(206, 231, 253))
    colour_window_buttons(picture, 2)
    return picture


def with_sheet(window, path):
    sheet = open_sheet(path)
    scale = min(2 / 3, TALLEST_SHEET / sheet.height)
    sheet = sheet.resize((round(sheet.width * scale), round(sheet.height * scale)), Image.LANCZOS)
    window = dimmed(window)
    window.paste(sheet, ((window.width - sheet.width) // 2, (window.height - sheet.height) // 2),
                 rounded_mask(*sheet.size, 24))
    return window


def choice_picture(submenu, choice):
    name = picture_name(submenu, choice)
    if submenu == "Paper Texture":
        return paper_picture(name)
    window = recorded_window(name)
    sheet = RECORDED / f"sheet-{choice.rstrip('…')}.png"
    if submenu in ("Writing Room", "Read One Colour") and sheet.exists():
        window = with_sheet(window, sheet)
    return window


def save_picture(picture, submenu, choice):
    quality = 92 if submenu == "Paper Texture" else 74
    file = PICTURES / f"{picture_name(submenu, choice)}.webp"
    picture.resize(PICTURE_SIZE, Image.LANCZOS).save(file, quality=quality, method=6)


def save_typing_feels(feels):
    log = json.loads((RECORDED / "log.json").read_text())
    volumes = [sound["volume"] for sound in log["sounds"] if sound["phase"] == "down"]
    volumes = volumes[-KEYS_PER_FEEL * len(feels):]
    for index, feel in enumerate(feels):
        played = volumes[index * KEYS_PER_FEEL:(index + 1) * KEYS_PER_FEEL]
        save_picture(volume_picture(played, max(volumes)), "Typing Feel", feel)


def place_on_board(board, picture, position, corner, width):
    picture = picture.resize((width, round(picture.height * width / picture.width)), Image.LANCZOS)
    x, y = position
    cast_shadow(board, position, picture.size, corner, drop=14, blur=22)
    ImageDraw.Draw(board).rounded_rectangle((x - 2, y - 2, x + picture.width + 1, y + picture.height + 1), corner + 2,
                                            outline=(138, 75, 224), width=2)
    board.paste(picture, position, rounded_mask(*picture.size, corner))


def save_readme_picture():
    """The open menu, beside six things it can do."""
    margin, gap, row_gap = 60, 40, 30
    board = Image.new("RGB", (2000, 1346), (42, 11, 102))
    menu = Image.open(RECORDED / "menu-root.png").convert("RGB")
    menu_width, menu_height = round(menu.width * 1.36), round(menu.height * 1.36)
    place_on_board(board, menu, (margin, (board.height - menu_height) // 2), 18, menu_width)

    examples = [("Chapter Ornament", "Victorian"), ("Highlighter", "Honey"), (None, "Floral Rule"),
                ("Illuminated Initial", "Gold"), ("Writing Room", "Rhythm"), ("Signature", "Cursive Paragraph")]
    left = margin + menu_width + margin
    width = (board.width - left - margin - gap) // 2
    height = round(width * PICTURE_SIZE[1] / PICTURE_SIZE[0])
    top = (board.height - height * 3 - row_gap * 2) // 2
    for index, (submenu, choice) in enumerate(examples):
        row, column = divmod(index, 2)
        picture = Image.open(PICTURES / f"{picture_name(submenu, choice)}.webp").convert("RGB")
        position = (left + column * (width + gap), top + row * (height + row_gap))
        place_on_board(board, picture, position, 16, width)
    board.save(ROOT / "media/screens/slash-menu.png", optimize=True)


def finish():
    PICTURES.mkdir(parents=True, exist_ok=True)
    for submenu, choices in GROUPS:
        if submenu == "Typing Feel":
            save_typing_feels(choices)
            continue
        for choice in choices:
            save_picture(choice_picture(submenu, choice), submenu, choice)
    save_readme_picture()


if __name__ == "__main__":
    {"script": write_script, "finish": finish}[sys.argv[1]]()
