"""The words on the help pages live in copy.json. This turns them into HTML.

**name** is a menu name, [[⌘ N]] is keys to press, `x` is something typed, [text](page.html) is a link.
"""
import html
import json
import re
from pathlib import Path

COPY = json.loads((Path(__file__).parent / "copy.json").read_text())
REPO = "https://github.com/varnaa/spillbook"
LINK_NAMES = {"REPO": REPO, "ISSUES": REPO + "/issues", "NOTICES": REPO + "/blob/main/THIRD-PARTY-NOTICES.md"}
SPOKEN_KEYS = {
    "⌘": "Command", "⇧": "Shift", "⌃": "Control", "⌥": "Option", "⌫": "Backspace",
    "=": "equals", "-": "minus", "/": "slash",
}
ANY_MARK = re.compile(r"\[\[(.+?)\]\]|\*\*(.+?)\*\*|`(.+?)`|\[([^\]]+)\]\([^)]+\)")


def key_caps(shortcut):
    """Draws each key of a shortcut such as "⇧ ⌘ S", with the key names for a screen reader."""
    keys = shortcut.split()
    spoken = " ".join(SPOKEN_KEYS.get(key, key) for key in keys)
    return f'<span role="img" aria-label="{spoken}">' + "".join(f"<kbd>{key}</kbd>" for key in keys) + "</span>"


def link(match):
    text, target = match.groups()
    return f'<a href="{LINK_NAMES.get(target, target)}">{text}</a>'


def words(name):
    """One entry of copy.json as HTML."""
    text = html.escape(COPY[name], quote=False)
    text = re.sub(r"\[\[(.+?)\]\]", lambda match: key_caps(match[1]), text)
    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", link, text)
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    return re.sub(r"`(.+?)`", r"<code>\1</code>", text)


def plain_words(name):
    """The same words with no marks, for places that cannot hold HTML."""
    return ANY_MARK.sub(lambda match: match[match.lastindex], COPY[name])
