"""Turns the recorded window pictures and key log into a film. Run from build/film: render.py NAME

The film is described by NAME.film.json, from films.py, and NAME/log.json, from the recorder.
"""
import bisect
import functools
import json
import subprocess
import sys
from multiprocessing import Pool
from pathlib import Path
from typing import NamedTuple

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

import audio
from frame import colour_window_buttons, rounded_mask

ROOT = Path(__file__).resolve().parents[2]
MEDIA = ROOT / "media"
FONT = str(ROOT / "brand/courier-prime-latin-400-normal.ttf")
FPS = 60
WORKERS = 5

NIGHT, VIOLET, GOLD, WHITE = (42, 11, 102), (138, 75, 224), (255, 189, 0), (255, 255, 255)
SHEET_PAPER = (246, 247, 250)
TAGLINE = "Spill your brains out."
SHEET_CORNER = 48
SHEET_SCALE = 2.9 / 3
CAPTION_FADE = 0.2


class Layout(NamedTuple):
    """Sizes that differ between a wide and a square film, in pixels of the film."""
    window_top: int         # with the whole window in view
    line_centre: int        # where the typed line sits when the camera is closer
    text_inset: int         # from the window's edge to its text, in points of the window
    caption_size: int
    caption_margin: int     # both sides together
    caption_bottom: int     # from the caption's middle to the bottom edge
    logo_width: int
    tagline_size: int


WIDE = Layout(45, 530, 120, 58, 260, 78, 1180, 64)
SQUARE = Layout(40, 500, 22, 46, 90, 82, 900, 50)


class Frame(NamedTuple):
    """Everything one frame shows. Frames that are equal look the same, so they are drawn once."""
    kind: str               # "app", "black" or "end"
    fade: float = 0.0       # how far the end card's line, or the sheet, has faded in
    state: int = 0
    camera: tuple = ()
    caption: int | None = None
    caption_opacity: float = 0.0
    sheet: str | None = None


def ease(progress):
    """Slow, fast, slow, from 0 to 1."""
    x = max(0, min(1, progress))
    return x * x * x * (x * (6 * x - 15) + 10)


@functools.cache
def font(size):
    return ImageFont.truetype(FONT, size)


def wrapped(text, size, width):
    lines = [""]
    for word in text.split(" "):
        longer = f"{lines[-1]} {word}".strip()
        if lines[-1] and font(size).getlength(longer) > width:
            lines.append(word)
        else:
            lines[-1] = longer
    return lines


def timestamp(seconds):
    return "%02d:%02d:%06.3f" % (seconds // 3600, seconds // 60 % 60, seconds % 60)


class Film:
    def __init__(self, name):
        self.name = name
        self.script = json.loads(Path(f"{name}.film.json").read_text())
        self.log = json.loads(Path(name, "log.json").read_text())
        self.states = self.log["states"]
        self.state_times = [state["t"] for state in self.states]
        self.width, self.height = self.size = self.script["W"], self.script["H"]
        self.layout = SQUARE if self.width == self.height else WIDE
        self.zooms = sorted({move["S"] for move in self.script["cam"]})
        self.typed_line = next((state["caret"][1] + state["caret"][2] / 2 for state in self.states
                                if state["caret"] and state["chars"] > 1), 290)

    # What each frame shows.

    def camera(self, seconds):
        """The zoom, and where the window's top left corner is in the film."""
        moves = self.script["cam"]
        index = max(0, bisect.bisect_right([move["t"] for move in moves], seconds + 1e-6) - 1)
        here = there = moves[index]
        progress = 0
        if index + 1 < len(moves) and not moves[index + 1].get("cut"):
            there = moves[index + 1]
            progress = ease((seconds - here["t"]) / (there["t"] - here["t"]))
        zoom = np.exp(np.log(here["S"]) * (1 - progress) + np.log(there["S"]) * progress)
        text_left = here["sx"] * (1 - progress) + there["sx"] * progress
        left = text_left - self.layout.text_inset * zoom
        return round(float(zoom), 4), round(float(left), 2), round(float(self.window_top(zoom)), 2)

    def window_top(self, zoom):
        """Zoomed out, the window hangs from the top. Closer, its typed line stays in the middle.

        The third zoom is the opening close-up, which also keeps the film's bottom edge covered.
        """
        whole, reading, *closest = self.zooms
        closeness = min(1, (zoom - whole) / (reading - whole))
        centred = self.layout.line_centre - self.typed_line * zoom
        top = self.layout.window_top * (1 - closeness) + centred * closeness
        if closeness == 1:
            top = min(top, 0)
        if closest and zoom > reading:
            gap = max(0, self.height - self.log["h"] * zoom - top)
            top += (zoom - reading) / (closest[-1] - reading) * gap
        return top

    def frame(self, number):
        seconds = number / FPS + 1e-4
        overlay = next((item for item in self.script["over"] if item["a"] <= seconds < item["b"]), None)
        kind = overlay["kind"] if overlay else None
        if kind == "black" or seconds < self.script["marks"].get("open", 0):
            return Frame("black")
        if kind == "end":
            return Frame("end", fade=round(ease((seconds - overlay["a"] - 0.55) / 0.5), 2))
        caption, opacity = self.caption_at(seconds)
        return Frame("app", fade=round(ease((seconds - overlay["a"]) / 0.3), 2) if overlay else 0,
                     state=bisect.bisect_right(self.state_times, seconds) - 1, camera=self.camera(seconds),
                     caption=caption, caption_opacity=opacity, sheet=kind)

    def caption_at(self, seconds):
        for index, caption in enumerate(self.script["caps"]):
            if caption["a"] <= seconds < caption["b"]:
                if caption["accent"] is not None:
                    return index, 1.0
                since, left = seconds - caption["a"], caption["b"] - seconds
                return index, round(min(1, since / CAPTION_FADE, left / CAPTION_FADE), 2)
        return None, 0.0

    # Drawing.

    def draw(self, frame):
        """One frame as raw RGB bytes."""
        if frame.kind == "black":
            return Image.new("RGB", self.size).tobytes()
        if frame.kind == "end":
            return self.end_card(frame.fade).tobytes()
        canvas = self.window(frame)
        if frame.sheet:
            canvas = self.with_sheet(canvas, frame)
        if frame.caption is not None:
            self.draw_caption(canvas, self.script["caps"][frame.caption], frame.caption_opacity)
        return canvas.tobytes()

    @functools.lru_cache(maxsize=6)
    def recorded(self, state):
        picture = Image.open(Path(self.name, self.states[state]["file"])).convert("RGB")
        colour_window_buttons(picture, picture.width / self.log["w"])
        return picture

    def window(self, frame):
        """The part of the window the camera sees, with round corners and a shadow when its edges are in view."""
        recorded = self.recorded(frame.state)
        zoom, left, top = frame.camera
        right, bottom = left + self.log["w"] * zoom, top + self.log["h"] * zoom
        seen = (max(0, round(left)), max(0, round(top)),
                min(self.width, round(right)), min(self.height, round(bottom)))
        width, height = seen[2] - seen[0], seen[3] - seen[1]

        def in_recording(position, edge, limit):
            return min(limit, max(0, (position - edge) / zoom * (recorded.width / self.log["w"])))
        source = (in_recording(seen[0], left, recorded.width), in_recording(seen[1], top, recorded.height),
                  in_recording(seen[2], left, recorded.width), in_recording(seen[3], top, recorded.height))
        part = recorded.resize((width, height), Image.LANCZOS, box=source)
        if left <= 0 and top <= 0 and right >= self.width and bottom >= self.height:
            return part

        canvas = Image.new("RGB", self.size, NIGHT)
        self.shadow(canvas, (left, top, right, bottom), 20, 0.55)
        corner = round(12 * zoom) if left > 0 or right < self.width else 1
        border = Image.new("RGB", (width + 4, height + 4), VIOLET)
        sides_in_view = seen[0] > 0 and seen[2] < self.width
        border_mask = rounded_mask(*border.size, corner + 2) if sides_in_view else None
        canvas.paste(border, (seen[0] - 2, seen[1] - 2), border_mask)
        whole = rounded_mask(round(right) - round(left), round(bottom) - round(top), corner)
        x, y = round(left), round(top)
        canvas.paste(part, seen[:2], whole.crop((seen[0] - x, seen[1] - y, seen[2] - x, seen[3] - y)))
        return canvas

    def shadow(self, canvas, box, corner, strength):
        """Drawn at a quarter of the size, because a blur this wide is slow."""
        left, top, right, bottom = box
        shade = Image.new("L", (self.width // 4, self.height // 4), 0)
        quarter = [edge / 4 for edge in (left, top + 14, right, bottom + 14)]
        ImageDraw.Draw(shade).rounded_rectangle(quarter, corner / 4, fill=int(255 * strength))
        canvas.paste((0, 0, 0), (0, 0), shade.filter(ImageFilter.GaussianBlur(9)).resize(self.size))

    def with_sheet(self, canvas, frame):
        """A writing tool's sheet, sliding up over the dimmed window."""
        sheet = Image.open(Path(self.name, f"{frame.sheet}.png")).convert("RGBA")
        sheet = sheet.resize((int(sheet.width * SHEET_SCALE), int(sheet.height * SHEET_SCALE)), Image.LANCZOS)
        window_middle = self.layout.window_top + self.log["h"] * frame.camera[0] / 2
        left = int(self.width / 2 - sheet.width / 2)
        top = int(window_middle - sheet.height / 2 + 4 - 24 * (1 - frame.fade))
        box = (left, top, left + sheet.width, top + sheet.height)
        without = Image.blend(canvas, Image.new("RGB", self.size, NIGHT), 0.28 * frame.fade)
        with_it = without.copy()
        self.shadow(with_it, box, SHEET_CORNER, 0.4)
        ImageDraw.Draw(with_it).rounded_rectangle(box, SHEET_CORNER, fill=SHEET_PAPER)
        with_it.paste(sheet, (left, top), sheet)
        return Image.blend(without, with_it, frame.fade)

    def draw_caption(self, canvas, caption, opacity):
        size = self.layout.caption_size
        if caption["accent"]:
            lines = [[(caption["accent"], GOLD)]]
            if caption["text"]:
                lines[0].append(("  " + caption["text"], WHITE))
        else:
            lines = [[(line, WHITE)] for line in
                     wrapped(caption["text"], size, self.width - self.layout.caption_margin)]
        widths = [sum(font(size).getlength(text) for text, _ in line) for line in lines]
        line_height = int(size * 1.12)
        middle_x, middle_y = self.width / 2, self.height - self.layout.caption_bottom
        half_width, half_height = max(widths) / 2, line_height * len(lines) / 2

        layer = Image.new("RGBA", self.size, (0, 0, 0, 0))
        pen = ImageDraw.Draw(layer)
        pen.rounded_rectangle((middle_x - half_width - 34, middle_y - half_height - 16,
                               middle_x + half_width + 34, middle_y + half_height + 16), 24, fill=(*NIGHT, 255))
        for number, (line, width) in enumerate(zip(lines, widths)):
            x, y = middle_x - width / 2, middle_y - half_height + line_height * (number + 0.5) + 3
            for text, colour in line:
                pen.text((x, y), text, font=font(size), fill=(*colour, 255), anchor="lm")
                x += font(size).getlength(text)
        if opacity < 1:
            layer.putalpha(layer.getchannel("A").point(lambda alpha: int(alpha * opacity)))
        canvas.paste(layer, (0, 0), layer)

    def end_card(self, fade):
        card = Image.new("RGB", self.size, NIGHT)
        logo = Image.open("logo.png").convert("RGBA")
        width = self.layout.logo_width
        logo = logo.resize((width, int(logo.height * width / logo.width)), Image.LANCZOS)
        top = int(self.height / 2 - logo.height / 2 - 60)
        card.paste(logo, ((self.width - width) // 2, top), logo)
        if fade > 0:
            colour = tuple(int(channel + (255 - channel) * fade) for channel in NIGHT)
            ImageDraw.Draw(card).text((self.width / 2, top + logo.height + 90), TAGLINE,
                                      font=font(self.layout.tagline_size), fill=colour, anchor="mm")
        return card

    # Files.

    def render(self):
        """Writes the film, its poster picture and its captions into media/."""
        frames = [self.frame(number) for number in range(round(self.script["dur"] * FPS))]
        seconds = len(frames) / FPS
        distinct = [frame for index, frame in enumerate(frames) if index == 0 or frame != frames[index - 1]]
        print(self.name, "frames", len(frames), "drawn", len(distinct), "dur", seconds)
        self.warn_if_caret_off_screen()
        sound = audio.mix(self.log["sounds"], seconds)
        sound.astype(np.float32).tofile(f"{self.name}.f32")
        print("mix", audio.loudness_and_peak(sound))
        self.write_video(frames, distinct)
        poster = self.draw(self.frame(round(self.script["poster"] * FPS)))
        Image.frombytes("RGB", self.size, poster).save(MEDIA / f"{self.name}-poster.jpg", quality=90)
        self.write_captions()

    def warn_if_caret_off_screen(self):
        for state in self.states:
            if state["caret"] and state["chars"] and state["t"] > 0:
                zoom, left, _ = self.camera(state["t"] + 0.001)
                caret = left + state["caret"][0] * zoom
                if caret > self.width - 20:
                    print("caret off screen", state["t"], round(caret))

    def write_video(self, frames, distinct):
        """Draws each distinct frame once and feeds ffmpeg, repeating frames where nothing moves."""
        command = [
            "ffmpeg", "-y", "-v", "error",
            "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{self.width}x{self.height}", "-r", str(FPS), "-i", "-",
            *audio.RAW_STEREO, "-i", f"{self.name}.f32",
            "-vf", "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p",
            "-c:v", "libx264", "-preset", "medium", "-crf", "18",
            "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
            "-c:a", "aac", "-b:a", "256k", "-t", str(len(frames) / FPS), "-movflags", "+faststart",
            str(MEDIA / f"{self.name}.mp4"),
        ]
        with subprocess.Popen(command, stdin=subprocess.PIPE) as encoder, \
                Pool(WORKERS, start_worker, [self.name]) as pool:
            pictures = pool.imap(draw_in_worker, distinct, 8)
            for index, frame in enumerate(frames):
                if index == 0 or frame != frames[index - 1]:
                    picture = next(pictures)
                encoder.stdin.write(picture)
        if encoder.returncode:
            raise subprocess.CalledProcessError(encoder.returncode, command)

    def write_captions(self):
        cues = [(caption["a"], caption["b"], ", ".join(filter(None, (caption["accent"], caption["text"]))))
                for caption in self.script["caps"]]
        cues.append((self.script["marks"]["logo"], self.script["dur"], f"Spillbook. {TAGLINE}"))
        with open(MEDIA / f"{self.name}.vtt", "w") as file:
            file.write("WEBVTT\n\n")
            file.write("\n".join(f"{timestamp(start)} --> {timestamp(end)}\n{text}\n" for start, end, text in cues))


worker_film = None


def start_worker(name):
    """Each drawing process reads the film once and keeps it."""
    global worker_film
    worker_film = Film(name)


def draw_in_worker(frame):
    return worker_film.draw(frame)


if __name__ == "__main__":
    Film(sys.argv[1]).render()
