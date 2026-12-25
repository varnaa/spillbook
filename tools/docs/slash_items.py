"""Everything in the app's slash menu, in the app's order and under the app's names.

slash_menu.json is what the running app really lists. check() stops the build when this file and the app disagree.
"""
import json
import re
from pathlib import Path

# (submenu, its choices). None is the first level of the menu.
GROUPS = [
    (None, ["Typewriter Pull Quote", "Vintage Rule", "Ornamental Rule", "Floral Rule", "Double Rule",
            "Moon Phases Rule", "Orbit Rule", "Literal Slash", "Add Vintage Initial"]),
    ("Highlighter", ["Lagoon", "Rose", "Honey", "Sage", "Lavender", "Remove Highlight"]),
    ("Read One Colour", ["Lagoon", "Rose", "Honey", "Sage", "Lavender", "Name the Colours…"]),
    ("Pocket", ["Tuck a Thought Away…"]),
    ("Typing Feel", ["Natural", "Original"]),
    ("Writing Room", ["Scene Roulette", "Echoes", "Rhythm", "Time Capsule", "Read Aloud / Stop"]),
    ("Title Divider", ["None", "Fleuron", "Diamond", "Floral", "Stars", "Orbit", "Crescents"]),
    ("Planet", ["Theme Default", "None", "Surya (Sun)", "Chandra (Moon)", "Mangala (Mars)", "Budha (Mercury)",
                "Guru (Jupiter)", "Shukra (Venus)", "Shani (Saturn)", "Rahu (North Node)", "Ketu (South Node)"]),
    ("Font", ["Theme Default", "American Typewriter", "Georgia", "Baskerville", "Courier", "Menlo", "Palatino",
              "Helvetica Neue"]),
    ("Paper Texture", ["None", "Parchment", "Aged Ivory", "Linen", "Faded Stationery"]),
    ("Illuminated Initial", ["Standard", "Gold", "Ruby", "Emerald", "Sapphire"]),
    ("Poetry", ["Off", "Centered"]),
    ("Signature", ["Off", "Cursive Paragraph"]),
    ("Chapter Ornament", ["None", "Botanical", "Celestial", "Victorian", "Planets"]),
]


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def picture_name(submenu, choice):
    return f"{slug(submenu or 'insert')}-{slug(choice)}"


def check():
    """Compares GROUPS with the app's own list, order included, and returns how many choices there are."""
    menu = json.loads((Path(__file__).parent / "slash_menu.json").read_text())
    in_app = [(None, item["title"]) for item in menu if not item["choices"]]
    # The app prints the ornament after a divider's name.
    in_app += [(item["title"], choice.split("    ")[0]) for item in menu for choice in item["choices"]]
    here = [(submenu, choice) for submenu, choices in GROUPS for choice in choices]
    if here != in_app:
        raise SystemExit(f"slash_items.py and the app's slash menu differ: {set(here) ^ set(in_app) or 'the order'}")
    return len(in_app)
