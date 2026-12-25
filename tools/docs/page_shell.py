"""What every help page shares: the head, the top bar, the chapter list, the planets and the footer."""
import html
import re
from pathlib import Path

from copy_text import REPO, words

DOCS = Path(__file__).resolve().parents[2] / "docs"
SITE = "https://houseofvarnaa.com/spillbook/"
DOWNLOAD = REPO + "/releases/latest/download/Spillbook.dmg"

CHAPTER_GROUPS = [
    (words("nav.g1"), [
        ("welcome.html", words("welcome.title")),
        ("getting-started.html", words("start.title")),
    ]),
    (words("nav.g2"), [
        ("pages-and-titles.html", words("pages.title")),
        ("slash-menu.html", words("slash.title")),
        ("writing-tools.html", words("tools.title")),
        ("stray-thoughts.html", words("stray.title")),
    ]),
    (words("nav.g3"), [
        ("themes.html", words("themes.title")),
        ("sounds.html", words("sounds.title")),
    ]),
    (words("nav.g4"), [
        ("shortcuts.html", words("keys.title")),
        ("privacy-and-files.html", words("privacy.title")),
        ("faq.html", words("faq.title")),
    ]),
]
CHAPTERS = [chapter for _, chapters in CHAPTER_GROUPS for chapter in chapters]
# Every chapter has its own House of Varnaa planet; the last one is a comet.
PLANETS = {
    "index.html": "surya",
    "welcome.html": "surya",
    "getting-started.html": "mangala",
    "pages-and-titles.html": "budha",
    "slash-menu.html": "guru",
    "writing-tools.html": "shani",
    "stray-thoughts.html": "chandra",
    "themes.html": "shukra",
    "sounds.html": "chandra",
    "shortcuts.html": "rahu",
    "privacy-and-files.html": "ketu",
    "faq.html": "comet",
}

FOOTER = f'''<footer><img src="assets/logo-on-dark.svg" width="160" height="34" alt="Spillbook">\
<span>Free, under GPL-3.0</span>
<a href="{REPO}">Source code</a><a href="{REPO}/issues">Report a problem</a>\
<span>Made by <a href="https://houseofvarnaa.com">Varnaa</a></span></footer>
'''


def head(file, title, description, styles):
    title, description = html.escape(title), html.escape(description)
    links = "".join(f'<link rel="stylesheet" href="assets/{style}">\n' for style in ("site.css", "film.css", *styles))
    return f'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<meta name="description" content="{description}">
<link rel="canonical" href="{SITE}{file}">
<link rel="icon" href="assets/favicon.svg" type="image/svg+xml">
<link rel="icon" href="assets/favicon-32.png" sizes="32x32">
<link rel="apple-touch-icon" href="assets/apple-touch-icon.png">
<meta name="theme-color" content="#4B12A8">
<meta property="og:type" content="website">
<meta property="og:site_name" content="Spillbook">
<meta property="og:title" content="{title}">
<meta property="og:description" content="{description}">
<meta property="og:url" content="{SITE}{file}">
<meta property="og:image" content="{SITE}assets/social.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="Spillbook. Spill your brains out.">
<meta name="twitter:card" content="summary_large_image">
{links}</head>
'''


def current(file, page):
    return ' aria-current="page"' if file == page else ""


def top_bar(page):
    return f'''<a class="skip" href="#main">Skip to the page</a>
<header class="bar"><a class="logo" href="index.html">\
<img src="assets/logo-on-dark.svg" width="217" height="46" alt="Spillbook, home"></a>
<nav aria-label="Site"><a href="welcome.html" class="keep"{current("welcome.html", page)}>Docs</a>\
<a href="sounds.html"{current("sounds.html", page)}>Sounds</a>\
<a href="themes.html"{current("themes.html", page)}>Themes</a><a href="{REPO}">Source</a></nav>
<a class="btn small" href="{DOWNLOAD}">Download</a></header>
'''


def planet(file):
    return f'<img src="assets/planets/{PLANETS[file]}.svg" width="52" height="52" alt="">'


def chapter_list(page):
    items = ""
    for group, chapters in CHAPTER_GROUPS:
        items += f'<li class="g">{group}</li>'
        for file, title in chapters:
            items += f'<li><a href="{file}"{current(file, page)}>{planet(file)}<span>{title}</span></a></li>'
    return f"<ul>{items}</ul>"


def orbit(number):
    """This chapter's planet, with the chapters before and after it further out."""
    def place(chapter, x, y, size):
        name = PLANETS[CHAPTERS[chapter % len(CHAPTERS)][0]]
        return (f'<image href="assets/planets/{name}.svg" x="{x - size / 2}" y="{y - size / 2}"'
                f' width="{size}" height="{size}"/>')
    planets = place(number, 250, 150, 150) + place(number - 1, 90, 207, 54) + place(number + 1, 414, 90, 60)
    return ('<svg class="orbit" viewBox="0 0 440 300" aria-hidden="true" fill="none">'
            '<g stroke-width="2" transform="rotate(-14 250 150)">'
            '<ellipse cx="250" cy="150" rx="118" ry="70" stroke="#FF4F9E"/>'
            '<ellipse cx="250" cy="150" rx="172" ry="108" stroke="#FFBD00"/>'
            '<ellipse cx="250" cy="150" rx="228" ry="146" stroke="#6A93FF"/></g>'
            '<g stroke-linecap="round"><path d="M432 14L352 40" stroke="#FF4F9E" stroke-width="5"/>'
            '<path d="M430 30L374 48" stroke="#FFBD00" stroke-width="3"/></g>'
            f'<circle cx="352" cy="40" r="7" fill="#fff"/>{planets}</svg>')


def contents(body):
    """Links to every section heading in the body."""
    headings = re.findall(r'<(?:section|article)[^>]* id="([^"]+)"[^>]*>.*?<h2>(.*?)</h2>', body, re.S)
    return "".join(f'<a href="#{anchor}">{re.sub("<.*?>", "", title)}</a>' for anchor, title in headings)


def turn_page(number):
    """Links to the chapters before and after this one. The last chapter leads back to the front page."""
    def link(label, file, title):
        return f'<a href="{file}">{planet(file)}<span><small>{words(label)}</small>{title}</span></a>'
    back = link("shell.prev", *CHAPTERS[number - 1]) if number else ""
    if number + 1 < len(CHAPTERS):
        return back + link("shell.next", *CHAPTERS[number + 1])
    return back + link("shell.front", "index.html", words("shell.live"))


def write_page(file, title, lede, description, body, layout="body", styles=()):
    number = [chapter for chapter, _ in CHAPTERS].index(file)
    (DOCS / file).write_text(head(file, f"{title} | Spillbook", description, styles) + f'''<body>
{top_bar(file)}<div class="docs"><nav class="side" aria-label="Docs">\
<button class="menu" aria-expanded="false" aria-controls="chapters">{words("shell.all")} <kbd>☰</kbd></button>\
<div id="chapters">{chapter_list(file)}</div></nav>
<main id="main"><header class="head dark"><div><h1>{html.escape(title)}</h1><p>{lede}</p></div>{orbit(number)}</header>
<nav class="toc" aria-label="On this page"><b>{words("shell.toc")}</b>{contents(body)}</nav>
<div class="{layout}">
{body}</div>
<nav class="turn" aria-label="Previous and next page">{turn_page(number)}</nav></main></div>
{FOOTER}<script src="assets/site.js"></script>
<script src="assets/film.js"></script>
</body></html>
''')
