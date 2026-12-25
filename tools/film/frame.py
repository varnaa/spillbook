"""Finishing touches the window pictures share: coloured window buttons, round corners, shadows."""
from PIL import Image, ImageDraw, ImageFilter

# Where macOS puts the close, minimise and zoom buttons, in points from the window's top left.
BUTTON_CENTRES = (15.95, 35.95, 55.95)
BUTTON_ROW = 13.95
BUTTON_RADIUS = 6
BUTTON_BOX = 16
BUTTON_COLOURS = ((255, 95, 87), (254, 188, 46), (40, 200, 64))
# Circles are drawn this many times too large and scaled down, which smooths their edges.
SMOOTHING = 4
SHEET_GREY = (246, 246, 246, 255)


def colour_window_buttons(picture, scale):
    """A window that is never shown has grey buttons. Paints them as they look on an active window."""
    box, radius = int(BUTTON_BOX * scale * SMOOTHING), int(BUTTON_RADIUS * scale * SMOOTHING)
    middle = box // 2
    dot = Image.new("L", (box, box), 0)
    ImageDraw.Draw(dot).ellipse((middle - radius, middle - radius, middle + radius, middle + radius), fill=255)
    dot = dot.resize((int(BUTTON_BOX * scale),) * 2, Image.LANCZOS)
    top = round(BUTTON_ROW * scale) - dot.height // 2
    for centre, colour in zip(BUTTON_CENTRES, BUTTON_COLOURS):
        picture.paste(colour, (round(centre * scale) - dot.width // 2, top), dot)


def rounded_mask(width, height, radius):
    side = radius * 2
    circle = Image.new("L", (side * SMOOTHING, side * SMOOTHING), 0)
    ImageDraw.Draw(circle).ellipse((0, 0, side * SMOOTHING - 1, side * SMOOTHING - 1), fill=255)
    circle = circle.resize((side, side), Image.LANCZOS)
    mask = Image.new("L", (width, height), 255)
    for right in (0, 1):
        for bottom in (0, 1):
            corner = circle.crop((right * radius, bottom * radius, (right + 1) * radius, (bottom + 1) * radius))
            mask.paste(corner, (right * (width - radius), bottom * (height - radius)))
    return mask


def cast_shadow(canvas, position, size, radius, drop, blur, strength=1.0):
    """Darkens the canvas under a rounded picture that is about to be pasted at position."""
    x, y = position
    shade = Image.new("L", canvas.size, 0)
    shade.paste(rounded_mask(*size, radius), (x, y + drop))
    shade = shade.filter(ImageFilter.GaussianBlur(blur)).point(lambda level: int(level * strength))
    canvas.paste((0, 0, 0), mask=shade)


def open_sheet(path):
    """A dialog the app drew. Its own backing is clear in the recording, so this puts the light one behind it."""
    sheet = Image.open(path).convert("RGBA")
    return Image.alpha_composite(Image.new("RGBA", sheet.size, SHEET_GREY), sheet).convert("RGB")


def dimmed(picture):
    return Image.blend(picture, Image.new("RGB", picture.size, (0, 0, 0)), 0.25)
