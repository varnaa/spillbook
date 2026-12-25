"""Turns the recorder's pictures of a clip into a video, a poster and a GIF. Used by clips.py."""
import subprocess
from multiprocessing import Pool
from pathlib import Path

from PIL import Image

from frame import cast_shadow, colour_window_buttons, dimmed, open_sheet, rounded_mask

ROOT = Path(__file__).resolve().parents[2]
CLIPS = ROOT / "docs/assets/clips"
RECORDED, FINISHED = Path("out"), Path("done")
WIDTH = 1280

# Sizes in the recorded pictures, which have two pixels to a point.
MENU_CORNER, SHEET_CORNER = 16, 30
MENU_ROW = 48
MENU_FROM_RIGHT = 330
SUBMENU_OVERLAP = 8
EDGE_SPACE = 30

VIDEO_FILTER = f"fps=30,scale={WIDTH}:-2:flags=lanczos:out_color_matrix=bt709:out_range=tv,format=yuv420p"
GIF_FILTER = ("fps=14,scale=880:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];"
              "[b][p]paletteuse=dither=none:diff_mode=rectangle")


def place(window, picture, position, corner):
    cast_shadow(window, position, picture.size, corner, drop=10, blur=18, strength=0.5)
    window.paste(picture, position, rounded_mask(*picture.size, corner))


def place_menu(window, shot):
    menu = Image.open(RECORDED / shot["menu"]).convert("RGB")
    left, top = window.width - menu.width - MENU_FROM_RIGHT, (window.height - menu.height) // 2
    place(window, menu, (left, top), MENU_CORNER)
    if "sub" in shot:
        submenu = Image.open(RECORDED / shot["sub"]).convert("RGB")
        lowest = window.height - submenu.height - EDGE_SPACE
        place(window, submenu, (left + menu.width - SUBMENU_OVERLAP, min(top + shot["row"] * MENU_ROW, lowest)),
              MENU_CORNER)


def with_sheet(window, path):
    sheet = open_sheet(path)
    scale = min(1, (window.height - 2 * EDGE_SPACE) / sheet.height)
    sheet = sheet.resize((round(sheet.width * scale), round(sheet.height * scale)), Image.LANCZOS)
    window = dimmed(window)
    place(window, sheet, ((window.width - sheet.width) // 2, (window.height - sheet.height) // 2), SHEET_CORNER)
    return window


def finished_picture(shot):
    """The window with its buttons, and the menu or sheet that was open."""
    window = Image.open(RECORDED / shot["file"]).convert("RGB")
    colour_window_buttons(window, 2)
    if shot["zoom"]:
        left, top, right, bottom = shot["zoom"]
        width, height = window.size
        window = window.resize(window.size, Image.LANCZOS,
                               box=(left * width, top * height, right * width, bottom * height))
    if "menu" in shot:
        place_menu(window, shot)
    if "sheet" in shot:
        window = with_sheet(window, RECORDED / shot["sheet"])
    return window


def join(name, listing, *options):
    """Runs ffmpeg on a list of files that follow each other."""
    list_file = Path(f"{name}.txt")
    list_file.write_text(listing)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(list_file), *options],
                   check=True)


def encode(clip):
    name, shots = clip
    listing = ""
    for number, shot in enumerate(shots):
        picture = finished_picture(shot)
        file = FINISHED / f"{name}-{number:03d}.png"
        picture.save(file, compress_level=1)
        listing += f"file '{file.resolve()}'\nduration {shot['seconds']:.3f}\n"
    # ffmpeg ignores the length of the last picture unless the file is named once more.
    listing += f"file '{file.resolve()}'\n"
    join(name, listing, "-vf", VIDEO_FILTER, "-c:v", "libx264", "-preset", "medium", "-crf", "21",
         "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
         "-movflags", "+faststart", str(CLIPS / f"{name}.mp4"))
    poster = picture.resize((WIDTH, round(WIDTH * picture.height / picture.width)))
    poster.save(CLIPS / f"{name}.webp", quality=82)


def encode_all(clips):
    FINISHED.mkdir(exist_ok=True)
    CLIPS.mkdir(parents=True, exist_ok=True)
    with Pool(4) as pool:
        pool.map(encode, clips.items(), 1)


def write_gifs(groups):
    """Each GIF in media/ shows several clips, one after the other."""
    for gif, names in groups.items():
        listing = "".join(f"file '{CLIPS / name}.mp4'\n" for name in names)
        join(gif, listing, "-vf", GIF_FILTER, "-loop", "0", str(ROOT / f"media/{gif}.gif"))
