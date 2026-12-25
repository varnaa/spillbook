"""Writes the ten help pages into docs/. Run: python3 tools/docs/build_pages.py

docs/index.html is written by hand. The published files in docs/ are plain HTML and need no build step to serve.
"""
import hashlib, html, json, pathlib, re, sys

from copy_text import T, keys, plain

DOCS = pathlib.Path(__file__).resolve().parents[2] / "docs"
SITE = "https://houseofvarnaa.com/spillbook/"
REPO = "https://github.com/varnaa/spillbook"
DMG = REPO + "/releases/latest/download/Spillbook-1.0.dmg"

THEMES = [
    ("Green Terminal", "#000000", "#82F598", "Menlo,Consolas,monospace", "Menlo", "Bright green on black."),
    ("Amber Terminal", "#000000", "#FFBC54", "Monaco,Menlo,Consolas,monospace", "Monaco", "Amber on black."),
    ("Moonlight", "#0D1520", "#CEE7FD", "Menlo,Consolas,monospace", "Menlo", "Pale blue on deep navy."),
    ("Ivory Paper", "#FFF9EB", "#302C26", "Georgia,serif", "Georgia", "Dark ink on light ivory."),
    ("Vintage Ribbon", "#E8D5AF", "#432E21", "'American Typewriter','Courier New',serif", "American Typewriter", "Dark brown on tan."),
    ("Blue Carbon", "#E6EEF1", "#18385C", "Courier,'Courier New',monospace", "Courier", "Navy on pale blue-grey."),
    ("Rose Letter", "#F7E6E0", "#502F38", "Baskerville,Georgia,serif", "Baskerville", "Plum on pale rose."),
    ("Midnight Press", "#211B18", "#F5DDB7", "'American Typewriter','Courier New',serif", "American Typewriter", "Warm light ink on dark brown."),
]
PACKS = [
    ("Office Keyboard", "The default. Alps SKCM Blue switches."),
    ("Typewriter", "An IBM Model M keyboard, under the name people know."),
    ("Terminal", "A keyclick generated from the VT220 terminal manual. The only one that isn't a recording."),
    ("Laptop Keys", "Drop Holy Panda switches."),
    ("Alpaca", ""),
    ("Cherry KC 1000", "A whole office keyboard, recorded with a studio microphone. It has the most recordings of any here."),
    ("Cherry MX Black", ""),
    ("Cherry MX Blue", ""),
    ("Cherry MX Brown", ""),
    ("Gateron Black Ink", ""),
    ("Gateron Red Ink", ""),
    ("Kailh Box Navy", ""),
    ("NovelKeys Cream", ""),
    ("Topre", ""),
    ("Turquoise Tealios", ""),
]
NAV = [
    (T("nav.g1"), [("welcome.html", T("welcome.title")), ("getting-started.html", T("start.title"))]),
    (T("nav.g2"), [("pages-and-titles.html", T("pages.title")), ("slash-menu.html", T("slash.title")), ("writing-tools.html", T("tools.title"))]),
    (T("nav.g3"), [("themes.html", T("themes.title")), ("sounds.html", T("sounds.title"))]),
    (T("nav.g4"), [("shortcuts.html", T("keys.title")), ("privacy-and-files.html", T("privacy.title")), ("faq.html", T("faq.title"))]),
]
ORDER = [p for _, group in NAV for p in group]
# Every chapter has its own House of Varnaa planet; the last one is a comet.
PLANET = dict(zip([u for u, _ in ORDER], "surya mangala budha guru shani shukra chandra rahu ketu comet".split()))
PLANET["index.html"] = "surya"


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", re.sub(r"<.*?>", "", text).lower()).strip("-")


def sec(title, body, wide=False):
    return f'<section class="sec{" wide" if wide else ""}" id="{slug(title)}"><h2>{title}</h2><div>{body}</div></section>\n'


def table(head, rows):
    return ("<table><thead><tr>" + "".join(f'<th scope="col">{h}</th>' for h in head) + "</tr></thead><tbody>"
            + "".join("<tr>" + "".join(f"<td>{c}</td>" for c in r) + "</tr>" for r in rows) + "</tbody></table>")


def steps(items):
    return '<ol class="steps">' + "".join(f"<li>{i}</li>" for i in items) + "</ol>"


def shot(name, alt, caption=""):
    cap = f"<figcaption>{caption}</figcaption>" if caption else ""
    return f'<figure><img src="assets/img/{name}.webp" width="1800" height="{1153 if name == 'hero-long' else 1113}" loading="lazy" alt="{html.escape(alt)}">{cap}</figure>'


def head(file, title, description):
    url = SITE + ("" if file == "index.html" else file)
    return f'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<meta name="description" content="{html.escape(description)}">
<link rel="canonical" href="{url}">
<link rel="icon" href="assets/favicon.svg" type="image/svg+xml">
<link rel="icon" href="assets/favicon-32.png" sizes="32x32">
<link rel="apple-touch-icon" href="assets/apple-touch-icon.png">
<meta name="theme-color" content="#4B12A8">
<meta property="og:type" content="website">
<meta property="og:site_name" content="Spillbook">
<meta property="og:title" content="{html.escape(title)}">
<meta property="og:description" content="{html.escape(description)}">
<meta property="og:url" content="{url}">
<meta property="og:image" content="{SITE}assets/social.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="Spillbook. Spill your brains out.">
<meta name="twitter:card" content="summary_large_image">
<link rel="stylesheet" href="assets/site.css">
<link rel="stylesheet" href="assets/film.css">
</head>
'''


def bar(current):
    def link(file, text, cls=""):
        here = ' aria-current="page"' if current == file else ""
        return f'<a href="{file}"{cls}{here}>{text}</a>'
    return f'''<a class="skip" href="#main">Skip to the page</a>
<header class="bar"><a class="logo" href="index.html"><img src="assets/logo-on-dark.svg" width="217" height="46" alt="Spillbook, home"></a>
<nav aria-label="Site">{link("welcome.html", "Docs", ' class="keep"')}{link("sounds.html", "Sounds")}{link("themes.html", "Themes")}<a href="{REPO}">Source</a></nav>
<a class="btn small" href="{DMG}">Download</a></header>
'''


FOOT = f'''<footer><img src="assets/logo-on-dark.svg" width="160" height="34" alt="Spillbook"><span>Free, under GPL-3.0</span>
<a href="{REPO}">Source code</a><a href="{REPO}/issues">Report a problem</a><span>Made by <a href="https://houseofvarnaa.com">Varnaa</a></span></footer>
'''


def planet(file):
    return f'<img src="assets/planets/{PLANET[file]}.svg" width="52" height="52" alt="">'


def orbit(at):
    """This chapter's planet, with the chapters before and after it further out."""
    def put(n, x, y, size):
        return f'<image href="assets/planets/{PLANET[ORDER[n % len(ORDER)][0]]}.svg" x="{x - size / 2}" y="{y - size / 2}" width="{size}" height="{size}"/>'
    return ('<svg class="orbit" viewBox="0 0 440 300" aria-hidden="true" fill="none"><g stroke-width="2" transform="rotate(-14 250 150)">'
            '<ellipse cx="250" cy="150" rx="118" ry="70" stroke="#FF4F9E"/><ellipse cx="250" cy="150" rx="172" ry="108" stroke="#FFBD00"/>'
            '<ellipse cx="250" cy="150" rx="228" ry="146" stroke="#6A93FF"/></g>'
            '<g stroke-linecap="round"><path d="M432 14L352 40" stroke="#FF4F9E" stroke-width="5"/><path d="M430 30L374 48" stroke="#FFBD00" stroke-width="3"/></g>'
            '<circle cx="352" cy="40" r="7" fill="#fff"/>'
            + put(at, 250, 150, 150) + put(at - 1, 90, 207, 54) + put(at + 1, 414, 90, 60) + "</svg>")


def page(file, title, lede, caps, body, description):
    side = "<ul>" + "".join(f'<li class="g">{g}</li>' + "".join(
        f'<li><a href="{u}"' + (' aria-current="page"' if u == file else "") + f">{planet(u)}<span>{t}</span></a></li>" for u, t in items) for g, items in NAV) + "</ul>"
    heads = re.findall(r'<(?:section|article)[^>]* id="([^"]+)"[^>]*>.*?<h2>(.*?)</h2>', body, re.S)
    toc = "".join(f'<a href="#{i}">{re.sub("<.*?>", "", t)}</a>' for i, t in heads)
    at = [u for u, _ in ORDER].index(file)
    turn = ""
    if at:
        turn += f'<a href="{ORDER[at-1][0]}">{planet(ORDER[at-1][0])}<span><small>{T("shell.prev")}</small>{ORDER[at-1][1]}</span></a>'
    if at + 1 < len(ORDER):
        turn += f'<a href="{ORDER[at+1][0]}">{planet(ORDER[at+1][0])}<span><small>{T("shell.next")}</small>{ORDER[at+1][1]}</span></a>'
    else:
        turn += f'<a href="index.html">{planet("index.html")}<span><small>{T("shell.front")}</small>{T("shell.live")}</span></a>'
    (DOCS / file).write_text(head(file, f"{title} | Spillbook", description) + f'''<body>
{bar(file)}<div class="docs"><nav class="side" aria-label="Docs"><button class="menu" aria-expanded="false" aria-controls="chapters">{T("shell.all")} <kbd>☰</kbd></button><div id="chapters">{side}</div></nav>
<main id="main"><header class="head dark"><div><h1>{html.escape(title)}</h1><p>{lede}</p></div>{orbit(at)}</header>
<nav class="toc" aria-label="On this page"><b>{T("shell.toc")}</b>{toc}</nav>
<div class="{"gallery" if file == "themes.html" else "body"}">
{body}</div>
<nav class="turn" aria-label="Previous and next page">{turn}</nav></main></div>
{FOOT}<script src="assets/site.js"></script>
<script src="assets/film.js"></script>
</body></html>
''')


def open_steps():
    return steps([T(f"open.{n}") for n in (1, 2, 3, 4)])


def film(name, title, text, cls, anchor):
    return f'''<section class="{cls} film" id="{anchor}"><div class="say"><h2>{title}</h2><p>{text}</p>
</div>
<div class="player"><video controls playsinline preload="metadata" width="1920" height="1080" poster="assets/{name}.jpg" aria-label="{title}"><source src="assets/{name}.mp4" type="video/mp4"></video><button type="button" hidden>Play</button></div></section>
'''


if __name__ == "__main__":
    import help_pages
    help_pages.docs()
    # Browsers keep scripts and styles for hours. A version in each link makes a new page load its own files.
    def stamp(match):
        version = hashlib.sha256((DOCS / match[1]).read_bytes()).hexdigest()[:8]
        return f'"{match[1]}?v={version}"'
    for page in DOCS.glob("*.html"):
        page.write_text(re.sub(r'"(assets/\w+\.(?:css|js))(?:\?v=\w+)?"', stamp, page.read_text()))
    print("Wrote the help pages")
