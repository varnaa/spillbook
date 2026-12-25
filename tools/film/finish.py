"""Finishes the still pictures into media/screens. Run from build/film."""
from pathlib import Path

from PIL import Image

from frame import colour_window_buttons, rounded_mask

SCREENS = Path(__file__).resolve().parents[2] / "media/screens"
CORNER = 22
EDGE = 2
EDGE_ON_DARK, EDGE_ON_LIGHT = (58, 64, 78), (176, 182, 194)
PAPER_SAMPLE = (300, 10)  # a spot with nothing but paper on every page
DARK_PAPER = 380  # red, green and blue added up


def finish(source):
    window = Image.open(source).convert("RGB")
    colour_window_buttons(window, 2)
    width, height = window.size
    is_dark = sum(window.getpixel(PAPER_SAMPLE)) < DARK_PAPER
    # A thin edge, so black pages do not melt into a dark website.
    inner = Image.new("L", window.size, 0)
    inner.paste(rounded_mask(width - 2 * EDGE, height - 2 * EDGE, CORNER - EDGE), (EDGE, EDGE))
    picture = Image.new("RGB", window.size, EDGE_ON_DARK if is_dark else EDGE_ON_LIGHT)
    picture.paste(window, (0, 0), inner)
    picture.putalpha(rounded_mask(width, height, CORNER))
    picture.save(SCREENS / source.name, optimize=True)


if __name__ == "__main__":
    SCREENS.mkdir(parents=True, exist_ok=True)
    for shot in Path("shots").glob("*.png"):
        finish(shot)
