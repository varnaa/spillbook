"""Writes the timed scripts of the three films. Run from build/film.

NAME.ops.json is for the recorder: what happens in the app, and when.
NAME.film.json is for render.py: what happens in the picture. In it, S is the zoom, sx is where the
left edge of the text sits, and a and b are when a caption or overlay starts and ends.
"""
import json
import random
from typing import NamedTuple

from words import CHOOSE, INKS, PLACE, PLANETS, STORY, THEMES, WAY

FRAMES_PER_SECOND = 60
UNTIL_THE_END = 99


def on_frame(seconds):
    """The nearest time a frame is shown."""
    return round(round(seconds * FRAMES_PER_SECOND) / FRAMES_PER_SECOND, 6)


class Film:
    """Collects what happens, in order. `now` is the time in seconds of the next thing."""

    def __init__(self, seed):
        self.now = 0.0
        self.random = random.Random(seed)
        self.steps = []
        self.captions = []
        self.camera = []
        self.overlays = []
        self.marks = {}

    def wait(self, seconds):
        self.now += seconds

    def do(self, action, /, **settings):
        self.steps.append(dict(op=action, t=on_frame(self.now), **settings))

    def release(self, key, at):
        self.steps.append(dict(op="up", t=at, s=key))

    def new_page(self, title="Untitled"):
        self.do("new", s=title)
        self.do("focus", s="body")

    def key(self, key, gap):
        """Types one key. The next one follows after `gap` seconds."""
        self.do("key", s=key)
        self.release(key, self.now + min(0.085, gap * 0.62) * self.random.uniform(0.85, 1.1))
        self.wait(gap)

    def type(self, text, gap, pauses=True):
        """Uneven gaps: quicker inside words, a breath between words, a pause after punctuation."""
        for index, letter in enumerate(text):
            pace = self.random.uniform(0.74, 1.24)
            if index and text[index - 1] == " ":
                pace *= 1.22
            elif letter == " ":
                pace *= 0.92
            else:
                pace *= 0.93
            if letter in ",.":
                pace = max(pace, 1)
                if pauses and index < len(text) - 1:
                    pace += 0.32 / gap
            self.key(letter, gap * pace)

    def tap(self, key, seconds):
        """A key that changes the app without typing text."""
        self.do("soundkey", s=key)
        self.release(key, self.now + seconds)

    def caption(self, text, seconds=None, start=None, accent=None):
        """Without a length it stays until the next caption. The accent is shown first, in gold."""
        start = self.now if start is None else start
        if self.captions and self.captions[-1]["b"] is None:
            self.end_caption(start)
        end = None if seconds is None else start + seconds
        self.captions.append(dict(a=start, b=end, text=text, accent=accent))

    def end_caption(self, at):
        self.captions[-1]["b"] = at

    def move_camera(self, view, **settings):
        self.camera.append(dict(t=self.now, **view, **settings))

    def overlay(self, kind, seconds):
        self.overlays.append(dict(kind=kind, a=on_frame(self.now), b=on_frame(self.now + seconds)))

    def end_card(self, seconds):
        self.overlays.append(dict(kind="end", a=on_frame(self.now), b=UNTIL_THE_END))
        self.marks["logo"] = self.now
        self.tap("\n", 0.1)
        self.wait(seconds)

    def save(self, name, width, height, poster):
        self.steps.sort(key=lambda step: step["t"])
        with open(f"{name}.ops.json", "w") as file:
            json.dump(self.steps, file)
        picture = dict(dur=on_frame(self.now), caps=self.captions, cam=self.camera, over=self.overlays,
                       marks=self.marks, W=width, H=height, poster=poster)
        with open(f"{name}.film.json", "w") as file:
            json.dump(picture, file, indent=1)


def view(zoom, text_left):
    return dict(S=zoom, sx=text_left)


# The short film, landscape and square.

class Shape(NamedTuple):
    """One shape of the short film: its picture size, window size, and the three camera positions."""
    width: int
    height: int
    window_width: float
    window_height: float
    scale: float
    close: dict
    reading: dict
    whole: dict


LANDSCAPE = Shape(1920, 1080, 1000.0, 484.0, 4.0,
                  close=view(4.5, 130), reading=view(2.18, 130), whole=view(1.72, 100 + 120 * 1.72))
SQUARE = Shape(1080, 1080, 600.0, 520.0, 3.2,
               close=view(2.7, 52), reading=view(1.81, 39), whole=view(1.6, 60 + 22 * 1.6))


def demo(name, shape):
    film = Film(seed=11)
    demo_opening(film, shape)
    demo_speeding_up(film, shape)
    film.wait(0.7)
    film.move_camera(shape.whole)
    film.wait(0.7)
    demo_every_keyboard(film, shape)
    film.overlay("black", 0.55)
    film.wait(0.55)
    film.end_card(3.1)
    film.save(name, shape.width, shape.height, poster=film.marks["logo"] - 1.2)


def demo_opening(film, shape):
    film.do("scale", v=shape.scale)
    film.do("win", w=shape.window_width, h=shape.window_height)
    film.do("size", v=34)
    film.do("theme", s="Green Terminal")
    film.do("pack", s="Office Keyboard")
    film.new_page(" ")
    film.do("header", on=False)
    film.do("auto", on=True)
    film.now = film.marks["open"] = 0.6
    film.move_camera(shape.close)
    slow_start = [("I", 0.62), ("'", 0.42), ("l", 0.4), ("l", 0.34), (" ", 0.4), ("f", 0.32), ("i", 0.29), ("n", 0.3),
                  ("d", 0.33), (" ", 0.38)]
    for letter, gap in slow_start:
        film.key(letter, gap)


def demo_speeding_up(film, shape):
    film.caption("Spill your brains out.", 3.6)
    film.type("my w", 0.19)
    film.move_camera(shape.close)
    # A typo, put right.
    film.type("ya", 0.17)
    film.wait(0.24)
    film.key("\b", 0.19)
    film.key("\b", 0.17)
    film.wait(0.07)
    film.type("ay", 0.15)
    film.move_camera(shape.reading)
    film.type(" one day.", 0.15)
    film.wait(0.5)
    film.caption("The sounds soften when you type fast.", 3.75)
    film.type(" I'll find my place someday, to tell my story", 0.066, pauses=False)
    film.move_camera(shape.reading)
    film.key(".", 0.3)


def demo_every_keyboard(film, shape):
    """The same sentence again, each phrase on another keyboard and theme."""
    phrases = [
        ("I'll find ", "Terminal", "Green Terminal"),
        ("my way ", "Cherry MX Blue", "Surya (Sun)"),
        ("one day. ", "Topre", "Blue Carbon"),
        ("I'll find ", "Alpaca", "Budha (Mercury)"),
        ("my place ", "Kailh Box Navy", "Midnight Press"),
        ("someday, ", "Laptop Keys", "Shukra (Venus)"),
        ("to tell ", "NovelKeys Cream", "Shani (Saturn)"),
        ("my story.", "Office Keyboard", "Rahu (North Node)"),
    ]
    film.marks["cut"] = film.now
    film.new_page(" ")
    film.do("header", on=False)
    film.move_camera(shape.reading, cut=True)
    for text, keyboard, theme in phrases:
        film.do("theme", s=theme)
        film.do("pack", s=keyboard)
        film.caption(theme, accent=keyboard)
        film.key(text[0], 0.2)
        film.type(text[1:], 0.094, pauses=False)
        film.wait(0.05)
    film.wait(0.35)
    film.move_camera(shape.reading)
    film.wait(0.8)
    film.move_camera(shape.whole)
    film.end_caption(film.now - 0.45)
    film.caption("When it gets loud, come back.", 1.9, start=film.now - 0.4)
    film.wait(1.5)


# The walkthrough.

FAR = view(1.72, 100 + 120 * 1.72)
NEAR = view(2.18, 130)


def walkthrough():
    film = Film(seed=5)
    walk_first_page(film)
    walk_keyboards(film)
    walk_themes(film)
    walk_planets(film)
    walk_pocket(film)
    walk_chapter(film)
    walk_highlights(film)
    walk_writing_tools(film)
    film.end_caption(film.now)
    film.end_card(3.4)
    film.save("walkthrough", 1920, 1080, poster=film.marks["gold"])


def walk_first_page(film):
    film.do("scale", v=3.0)
    film.do("win", w=1000.0, h=484.0)
    film.do("size", v=34)
    film.do("theme", s="Moonlight")
    film.do("pack", s="Office Keyboard")
    film.do("new", s="")
    film.do("focus", s="title")
    film.do("header", on=False)
    film.do("auto", on=True)
    film.do("header", on=False)
    film.move_camera(FAR)
    film.now = 0.35
    film.caption("Start a page. Give it a name.")
    film.wait(1.2)
    film.type("One day", 0.15)
    film.wait(0.5)
    film.key("\n", 0.8)
    film.caption("Just dump your thoughts and move on.")
    film.type(WAY, 0.21)
    film.wait(0.35)
    film.caption("The sounds soften when you type fast.")
    film.type(f" {PLACE} {STORY}", 0.07, pauses=False)
    film.wait(1.4)


def walk_keyboards(film):
    film.do("theme", s="Midnight Press")
    film.new_page()
    film.do("header", on=False)
    film.caption("Pick from 15 keyboards.")
    film.wait(1.7)
    for text, keyboard in [
        ("I'll find my way ", "Typewriter"),
        ("one day. ", "Cherry MX Blue"),
        ("I'll find my place ", "Topre"),
        ("someday, ", "Kailh Box Navy"),
        ("to tell ", "Laptop Keys"),
        ("my story.", "Terminal"),
    ]:
        film.do("pack", s=keyboard)
        film.caption("", accent=keyboard)
        film.type(text, 0.105, pauses=False)
        film.wait(0.32)
    film.wait(0.7)


def walk_themes(film):
    film.do("pack", s="Alpaca")
    film.new_page()
    film.do("text", s=f"{WAY} {PLACE}")
    film.do("header", on=False)
    film.caption("Pick from 8 themes.")
    film.wait(1.5)
    for number, theme in enumerate(THEMES, 1):
        film.do("theme", s=theme)
        film.tap(str(number), 0.09)
        film.caption("", accent=theme)
        film.wait(1.12)


def walk_planets(film):
    film.new_page()
    film.do("text", s=WAY)
    film.do("header", on=False)
    for number, planet in enumerate(PLANETS, 1):
        film.do("theme", s=planet)
        film.tap(str(number), 0.09)
        film.caption("", accent=planet)
        film.wait(0.95)
    film.do("theme", s="Rahu (North Node)")
    film.caption("The planet moves across the bottom as you type.")
    film.wait(0.6)
    film.type(f" {PLACE} {STORY}", 0.075, pauses=False)
    film.wait(1.2)


def walk_pocket(film):
    film.do("theme", s="Shani (Saturn)")
    film.new_page()
    film.do("header", on=False)
    film.caption("An unrelated thought turns up.")
    film.type("I'll find my place", 0.13)
    film.wait(0.4)
    film.do("noteopen", s="Tuck a Thought Away…")
    film.wait(0.4)
    film.caption("Put it in the pocket.")
    film.type("water the plants", 0.1)
    film.wait(0.5)
    film.key("\n", 0.7)
    film.type(" someday, to tell my story.", 0.11)
    film.wait(1.1)


def walk_chapter(film):
    film.do("theme", s="Midnight Press")
    film.do("pack", s="Office Keyboard")
    film.new_page("Chapter One")
    film.do("header", on=False)
    film.caption("Open a chapter.")
    film.wait(0.5)
    film.type(CHOOSE, 0.105)
    film.wait(0.5)
    film.do("caret", s="This is")
    film.move_camera(FAR)
    film.wait(0.7)
    film.move_camera(NEAR)
    film.caption("Press / to add an ornament.")
    film.wait(0.5)
    film.tap("/", 0.09)
    film.wait(0.7)
    film.do("style", k="chapter", s="Victorian")
    film.wait(1.9)
    film.caption("Start with a vintage initial.")
    film.wait(0.7)
    film.do("initial")
    film.wait(0.9)
    film.caption("Then make it gold.")
    film.do("style", k="illumination", s="Gold")
    film.marks["gold"] = film.now + 1
    film.wait(2.0)
    film.move_camera(NEAR)
    film.wait(0.6)
    film.move_camera(FAR)


def walk_highlights(film):
    film.do("theme", s="Ivory Paper")
    film.do("size", v=30)
    film.do("center", on=False)
    film.new_page()
    film.do("text", s="\n".join([WAY, PLACE, STORY, CHOOSE]))
    film.do("header", on=False)
    film.caption("Highlight the lines worth keeping.")
    film.wait(1.1)
    for line, ink in [(WAY, "Honey"), (PLACE, "Rose"), (CHOOSE, "Lagoon")]:
        film.do("select", s=line)
        film.wait(0.35)
        film.do("mark", v=INKS[ink])
        film.wait(0.75)
    film.wait(0.6)


def walk_writing_tools(film):
    film.do("tool", s="Echoes")
    film.do("tool", s="Rhythm")
    for tool, caption, seconds in [
        ("Echoes", "Echoes finds the words you repeat.", 4),
        ("Rhythm", "Rhythm counts the words in each sentence.", 4.4),
    ]:
        film.caption(caption)
        film.overlay(f"sheet-{tool}", seconds)
        film.wait(seconds)


if __name__ == "__main__":
    demo("demo", LANDSCAPE)
    demo("demo-square", SQUARE)
    walkthrough()
