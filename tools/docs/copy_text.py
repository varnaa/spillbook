"""The words on the help pages live in copy.json. This turns them into HTML.

**name** is a menu name, [[⌘ N]] is keys to press, `x` is something typed, [text](page.html) is a link.
"""
import html, json, pathlib, re

COPY = json.loads((pathlib.Path(__file__).parent / "copy.json").read_text())
REPO = "https://github.com/varnaa/spillbook"
PLACES = {"REPO": REPO, "ISSUES": REPO + "/issues", "NOTICES": REPO + "/blob/main/THIRD-PARTY-NOTICES.md"}
SPOKEN = {"⌘": "Command", "⇧": "Shift", "⌃": "Control", "=": "equals", "-": "minus", "/": "slash", "⌫": "Backspace"}


def keys(text):
    spoken = " ".join(SPOKEN.get(k, k) for k in text.split())
    return f'<span role="img" aria-label="{spoken}">' + "".join(f"<kbd>{k}</kbd>" for k in text.split()) + "</span>"


def T(name):
    text = html.escape(COPY[name], quote=False)
    text = re.sub(r"\[\[(.+?)\]\]", lambda m: keys(m[1]), text)
    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", lambda m: f'<a href="{PLACES.get(m[2], m[2])}">{m[1]}</a>', text)
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    return re.sub(r"`(.+?)`", r"<code>\1</code>", text)


def plain(name):
    """The same words with no marks, for places that cannot hold HTML."""
    return re.sub(r"\[\[(.+?)\]\]|\*\*(.+?)\*\*|`(.+?)`|\[([^\]]+)\]\([^)]+\)", lambda m: next(g for g in m.groups() if g), COPY[name])
