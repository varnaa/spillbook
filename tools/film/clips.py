"""Short silent clips of each font, theme and menu feature, recorded from the real app.

Run in build/film/clips with Recorder.app built as in make.sh:
    clips.py script     writes clips-a, -b and -c.json for the recorder, which draws into out/
    clips.py finish     writes docs/assets/clips/*.mp4 with posters, and media/*.gif
"""
import json
import sys
from pathlib import Path

import clip_videos
from recording import Recording
from words import CHOOSE, INKS, PLACE, STORY, WAY

sys.path.append(str(Path(__file__).resolve().parents[1] / "docs"))
from slash_items import slug  # noqa: E402

DUMP = "Just dump your thoughts and move on."
LOUD = "When it gets loud, come back."
SOOTHE = "Soothe yourself with the sounds of typing."
BRAINS = "Spill your brains out."
SHOTS = Path("shots.json")

# The part of the window the divider and ornament clips show, as fractions: left, top, right, bottom.
TITLE_AREA = [0.27, 0.06, 0.73, 0.52]
LETTERS_PER_DRAG = 3


class Clip:
    """A page in the app, and the pictures taken of it with how long each stays."""

    def __init__(self, app, name, theme, title, size=44, window=(900, 480), zoom=None):
        self.app, self.name, self.zoom = app, name, zoom
        self.shots = app.shots[name] = []
        app.window(*window)
        app.do("theme", s=theme)
        app.do("size", v=size)
        app.new_page(title)
        app.do("header", on=False)

    def snap(self, seconds, **overlay):
        """Takes a picture. `overlay` names a menu or sheet to put on top of it, see clip_videos.py."""
        file = f"{self.name}-{len(self.shots):03d}.png"
        self.app.do("header", on=False)
        self.app.do("snap", s=file)
        self.shots.append(dict(file=file, seconds=seconds, zoom=self.zoom, **overlay))
        return self

    def stay(self, seconds):
        """Keeps the last picture on screen for longer."""
        self.shots[-1]["seconds"] += seconds
        return self

    def type(self, text, gap=0.055, hold=0.5):
        for letter in text:
            self.app.do("key", s=letter)
            self.snap(gap * (1.7 if letter in ",." else 1))
        return self.stay(hold)

    def fill(self, *lines):
        """Puts text on the page at once, for clips that are not about typing."""
        self.app.do("text", s="\n".join(lines))
        self.app.do("end")

    def pick(self, choice, submenu=None, hold=0.9, at=None):
        if at:
            self.app.do("caret", s=at)
        self.app.pick(choice, submenu)
        self.app.do("end")
        return self.snap(hold)

    def note(self, command, line):
        """Opens one of the small notes, types a line into it and closes it."""
        self.app.do("noteopen", s=command)
        self.snap(0.4)
        for letter in line:
            self.app.do("notekey", s=letter)
            self.snap(0.055)
        self.stay(0.5)
        self.app.do("noteclose")
        return self.snap(0.4)

    def highlight(self, line, ink, hold=0.45):
        for part in growing(line):
            self.app.do("select", s=part)
            self.app.pick(ink, "Highlighter")
            self.app.do("end")
            self.snap(0.04)
        return self.stay(hold)


def growing(line):
    """The line as a pointer dragged over it selects it, a few letters more each time."""
    return [line[:end] for end in range(LETTERS_PER_DRAG, len(line) + LETTERS_PER_DRAG, LETTERS_PER_DRAG)]


FONTS = [
    ("American Typewriter", "Vintage Ribbon", f"{WAY} {CHOOSE}"),
    ("Georgia", "Ivory Paper", f"{CHOOSE} {WAY}"),
    ("Baskerville", "Rose Letter", f"{PLACE} to tell my story when it's said and done."),
    ("Courier", "Blue Carbon", DUMP),
    ("Menlo", "Green Terminal", f"{BRAINS} {WAY}"),
    ("Palatino", "Midnight Press", SOOTHE),
    ("Helvetica Neue", "Moonlight", f"{LOUD} {SOOTHE}"),
]


def fonts(app):
    for font, theme, text in FONTS:
        clip = Clip(app, "font-" + slug(font), theme, font, 64)
        app.pick(font, "Font")
        clip.snap(0.35).type(text, hold=1.3)


def theme_clip(app, theme, title, size):
    return Clip(app, "theme-" + slug(theme), theme, title, size).snap(0.3)


def themes(app):
    clip = theme_clip(app, "Green Terminal", "Loud", 50)
    clip.type(f"{LOUD}\n{BRAINS}", hold=1.3)

    clip = theme_clip(app, "Amber Terminal", "Brains out", 62)
    clip.type(DUMP).pick("Stars    · ✦ ·", "Title Divider", 1.3)

    clip = theme_clip(app, "Moonlight", "One day", 50)
    clip.type(WAY, hold=0.4).pick("Celestial", "Chapter Ornament", 0.6).type("\n" + PLACE, hold=1.2)

    clip = theme_clip(app, "Ivory Paper", "My life", 60)
    clip.type(CHOOSE, hold=0.4).pick("Gold", "Illuminated Initial", 0.6).highlight("choose my life", "Honey", 1.2)

    clip = theme_clip(app, "Vintage Ribbon", "My story", 46)
    clip.type(f"{PLACE} {STORY}", 0.05, hold=0.4)
    clip.pick("Victorian", "Chapter Ornament", 0.6).pick("Ruby", "Illuminated Initial", 1.4)

    clip = theme_clip(app, "Blue Carbon", "Dear me", 52)
    clip.type(f"{SOOTHE}\n\nVarnaa", hold=0.4).pick("Cursive Paragraph", "Signature", 1.5, at="Varnaa")

    clip = theme_clip(app, "Rose Letter", "Someday", 52)
    clip.type(f"{WAY}\n{PLACE}", hold=0.4)
    clip.pick("Centered", "Poetry", 0.7).pick("Floral    ❧ ─ ❧", "Title Divider", 1.3)

    clip = theme_clip(app, "Midnight Press", "Chapter One", 60)
    clip.type(CHOOSE, hold=0.4)
    clip.pick("Botanical", "Chapter Ornament", 0.6).pick("Gold", "Illuminated Initial", 1.4)


PLANETS = {
    "Surya (Sun)": f"{BRAINS} {WAY}",
    "Chandra (Moon)": f"{LOUD} {SOOTHE}",
    "Mangala (Mars)": "Spill your intrusive thoughts out.",
    "Budha (Mercury)": DUMP,
    "Guru (Jupiter)": f"{WAY} {BRAINS}",
    "Shukra (Venus)": SOOTHE,
    "Shani (Saturn)": f"{PLACE} to tell my story.",
    "Rahu (North Node)": CHOOSE,
    "Ketu (South Node)": f"{BRAINS} {LOUD}",
}


def planets(app):
    for theme, text in PLANETS.items():
        clip = Clip(app, "theme-" + slug(theme), theme, theme.split()[0], 46)
        app.do("orbit", v=0.34)
        clip.snap(0.35).type(text, hold=1.2)


def pocket(app):
    clip = Clip(app, "pocket", "Shani (Saturn)", "My story")
    app.do("orbit", v=0.42)
    clip.type(PLACE, hold=0.3).note("Tuck a Thought Away…", BRAINS).type(" to tell my story.", hold=1.0)


def back_of_the_page(app):
    clip = Clip(app, "back", "Ivory Paper", "My life", 46)
    clip.type(CHOOSE)
    app.do("do", s="Turn the Page Over")
    clip.snap(0.5)
    app.do("text", s="Spill your intrusive thoughts out.\nJust dump your thoughts.\n")
    clip.snap(0.4).type(WAY, hold=0.4)
    for part in growing(WAY):
        app.do("select", s=part)
        clip.snap(0.04)
    app.do("do", s="Lift to the Front")
    clip.snap(1.7)


def thread(app):
    clip = Clip(app, "thread", "Shukra (Venus)", "Someday")
    app.do("orbit", v=0.3)
    clip.type(PLACE, hold=0.3).note("Leave a Thread…", "to tell my story")
    app.do("do", s="New Page")
    app.do("focus", s="body")
    clip.snap(0.8)
    app.do("open", s="Someday")
    clip.snap(1.7).type(" to tell my story.", hold=1.0)


def ink_meanings(app):
    clip = Clip(app, "meanings", "Ivory Paper", "Keep these", 42)
    meanings = {"Honey": "Keep", "Rose": "Loud", "Lagoon": "Someday"}
    for ink, meaning in meanings.items():
        app.do("meaning", s=meaning, ink=ink)
    clip.fill(WAY, LOUD, PLACE, BRAINS)
    clip.snap(0.4)
    clip.highlight(WAY, "Honey: Keep", 0.3).highlight(LOUD, "Rose: Loud", 0.3).highlight(BRAINS, "Honey: Keep", 0.5)
    app.do("ink", v=INKS["Honey"], s="ink-keep.png", h=240.0, v3=3.0)
    clip.snap(2.4, sheet="ink-keep.png")
    # The names are a setting of the app, not of the page, so later clips would show them too.
    for ink in meanings:
        app.do("meaning", s="", ink=ink)


def highlighters(app):
    clip = Clip(app, "highlighters", "Ivory Paper", "Keep these", 42)
    clip.fill(WAY, DUMP, LOUD, BRAINS)
    clip.snap(0.5)
    for line, ink in ((WAY, "Honey"), (DUMP, "Rose"), (LOUD, "Lagoon"), (BRAINS, "Lavender")):
        clip.highlight(line, ink, 0.3)
    clip.stay(1)


def title_area_clip(app, name, theme, title, line):
    """A page with one centred line, shown close to its title."""
    clip = Clip(app, name, theme, title, 28, zoom=TITLE_AREA)
    app.do("text", s=line)
    return clip.pick("Centered", "Poetry", 0.5)


def dividers(app):
    clip = title_area_clip(app, "dividers", "Rose Letter", "Someday", WAY)
    for divider in ("Fleuron    ── ❦ ──", "Diamond    ── ◇ ──", "Floral    ❧ ─ ❧", "Stars    · ✦ ·",
                    "Orbit    ─ · ◯ · ─", "Crescents    ☾ ── ☽"):
        clip.pick(divider, "Title Divider")


def ornaments(app):
    clip = title_area_clip(app, "ornaments", "Midnight Press", "Chapter One", BRAINS)
    for ornament in ("Botanical", "Celestial", "Victorian", "Planets"):
        clip.pick(ornament, "Chapter Ornament", 1.0)


def big_letters(app):
    clip = Clip(app, "big-letters", "Vintage Ribbon", "My life", 66)
    clip.type(CHOOSE, hold=0.4)
    app.do("initial")
    for colour in ("Standard", "Gold", "Ruby", "Emerald", "Sapphire"):
        clip.pick(colour, "Illuminated Initial", 1.0)


def quotes(app):
    clip = Clip(app, "quotes", "Moonlight", "Spill", 40)
    app.pick("Typewriter Pull Quote")
    clip.snap(0.7).type(BRAINS, hold=0.4)
    app.do("end")
    clip.type("\n", hold=0.2)
    clip.pick("Ornamental Rule", hold=0.7).pick("Floral Rule", hold=0.7).pick("Double Rule", hold=1.5)


def poetry(app):
    clip = Clip(app, "poetry", "Rose Letter", "Someday", 40)
    clip.type("\n".join([WAY, PLACE, CHOOSE]), 0.045, hold=0.4).pick("Centered", "Poetry", 1.5)


def signature(app):
    clip = Clip(app, "signature", "Blue Carbon", "Dear me")
    clip.type(f"{DUMP}\n\nVarnaa").pick("Cursive Paragraph", "Signature", 1.7, at="Varnaa")


def stuck(app):
    clip = Clip(app, "stuck", "Ivory Paper", "Stuck", 40)
    clip.fill(WAY, PLACE, STORY)
    clip.snap(0.7)
    for tool in ("Echoes", "Rhythm"):
        app.do("tool", s=tool)
        clip.snap(1.7, sheet=f"sheet-{tool}.png")


def slash_menu(app):
    """The menu itself: / opens it, the arrow walks down, a submenu opens, a line turns gold."""
    clip = Clip(app, "menu", "Rahu (North Node)", "My life", 42, window=(1000, 620))

    def show_menu(name, seconds):
        file = f"menu-root-{slug(name)}.png"
        app.do("drawmenu", s=file, open=name)
        clip.snap(seconds, menu=file)

    def show_submenu(submenu, row, names, seconds):
        """`row` is the submenu's line in the menu, counted from the top, separators included."""
        for name in names:
            file = f"menu-sub-{slug(name)}.png"
            app.do("drawmenu", s=file, open=name, **{"in": submenu})
            clip.snap(seconds, row=row, menu=f"menu-root-{slug(submenu)}.png", sub=file)

    app.do("orbit", v=0.2)
    clip.type(BRAINS, hold=0.3)
    show_menu("", 0.5)
    for name in ("Highlighter", "Read One Colour", "Pocket", "Typing Feel", "Writing Room", "Title Divider", "Planet",
                 "Font", "Paper Texture", "Illuminated Initial"):
        show_menu(name, 0.16)
    show_submenu("Illuminated Initial", 17, ("Standard", "Gold"), 0.4)
    app.do("initial")
    clip.pick("Gold", "Illuminated Initial", 1.0)
    for name in ("Poetry", "Signature", "Chapter Ornament"):
        show_menu(name, 0.22)
    show_submenu("Chapter Ornament", 20, ("Botanical", "Celestial", "Victorian", "Planets"), 0.3)
    clip.pick("Planets", "Chapter Ornament", 0.8).highlight(BRAINS, "Honey", 1.6)


# Three parts that do not depend on each other, so three recorders can run at once.
PARTS = {
    "a": [fonts, themes],
    "b": [planets, pocket, back_of_the_page, thread, ink_meanings],
    "c": [highlighters, dividers, ornaments, big_letters, quotes, poetry, signature, stuck, slash_menu],
}


def write_scripts():
    shots = {}
    for part, clips in PARTS.items():
        app = Recording()
        app.do("scale", v=2.0)
        app.do("center", on=False)
        for add_clip in clips:
            add_clip(app)
        shots |= app.shots
        app.save(f"clips-{part}.json")
    SHOTS.write_text(json.dumps(shots))


def finish():
    clips = json.loads(SHOTS.read_text())
    planet_clips = ["theme-" + slug(theme) for theme in PLANETS]
    clip_videos.encode_all(clips)
    clip_videos.write_gifs({
        "planets": planet_clips,
        "notes": ["pocket", "back", "thread", "meanings"],
        "fonts": ["font-" + slug(font) for font, _, _ in FONTS],
        "themes": [name for name in clips if name.startswith("theme-") and name not in planet_clips],
        "slash-menu": ["menu"],
        "features": ["highlighters", "ornaments", "big-letters", "dividers", "quotes", "signature"],
    })


if __name__ == "__main__":
    {"script": write_scripts, "finish": finish}[sys.argv[1]]()
