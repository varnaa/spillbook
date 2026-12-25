"""Everything in the app's slash menu, in the app's order and under the app's names.

tools/film/slash.py records a picture for each and saves what the running app really lists
in slash_menu.json. check() stops the build if this file and the app disagree.
"""
import json, pathlib, re

FIRST = "{{COPY: name for the seven items on the first level: quote, four rules, slash, vintage initial}}"
# (name on the site, name in the app or None for the first level, choices)
GROUPS = [
    (FIRST, None, ["Typewriter Pull Quote", "Vintage Rule", "Ornamental Rule", "Floral Rule", "Double Rule", "Literal Slash", "Add Vintage Initial"]),
    ("Highlighter", "Highlighter", ["Lagoon", "Rose", "Honey", "Sage", "Lavender", "Remove Highlight"]),
    ("Typing Feel", "Typing Feel", ["Natural", "Original"]),
    ("Writing Room", "Writing Room", ["Scene Roulette", "Echoes", "Rhythm", "Time Capsule", "Read Aloud / Stop"]),
    ("Title Divider", "Title Divider", ["None", "Fleuron", "Diamond", "Floral", "Stars"]),
    ("Font", "Font", ["Theme Default", "American Typewriter", "Georgia", "Baskerville", "Courier", "Menlo", "Palatino", "Helvetica Neue"]),
    ("Paper Texture", "Paper Texture", ["None", "Parchment", "Aged Ivory", "Linen", "Faded Stationery"]),
    ("Illuminated Initial", "Illuminated Initial", ["Standard", "Gold", "Ruby"]),
    ("Poetry", "Poetry", ["Off", "Centered"]),
    ("Signature", "Signature", ["Off", "Cursive Paragraph"]),
    ("Chapter Ornament", "Chapter Ornament", ["None", "Botanical", "Celestial", "Victorian"]),
]
COUNT = sum(len(g[2]) for g in GROUPS)


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def picture(app, choice):
    return f"{slug(app or 'insert')}-{slug(choice)}"


def check():
    """The app's own list, as (submenu, choice) pairs, must match GROUPS in order."""
    menu = json.loads((pathlib.Path(__file__).parent / "slash_menu.json").read_text())
    listed = [(None, i["title"]) for i in menu if not i["choices"]]
    # The app prints the ornament after a divider's name.
    listed += [(i["title"], c.split("    ")[0]) for i in menu for c in i["choices"]]
    ours = [(g[1], c) for g in GROUPS for c in g[2]]
    if ours != listed:
        raise SystemExit(f"slash_items.py and the app's slash menu differ: {set(ours) ^ set(listed)}")
    return len(listed)
