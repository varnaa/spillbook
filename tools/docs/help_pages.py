"""The eleven help pages. The words are in copy.json, so this file holds only the layout and the app's own names."""
import html
import json
from typing import NamedTuple

import slash_items
from copy_text import REPO, key_caps, plain_words, words
from page_shell import DOWNLOAD, write_page
from slash_items import slug


class Theme(NamedTuple):
    name: str
    paper: str
    ink: str
    font_stack: str
    font: str


MENLO = "Menlo,Consolas,monospace"
MONACO = "Monaco,Menlo,Consolas,monospace"
COURIER = "Courier,'Courier New',monospace"
TYPEWRITER = "'American Typewriter','Courier New',serif"
BASKERVILLE = "Baskerville,Georgia,serif"

THEMES = [
    Theme("Green Terminal", "#000000", "#82F598", MENLO, "Menlo"),
    Theme("Amber Terminal", "#000000", "#FFBC54", MONACO, "Monaco"),
    Theme("Moonlight", "#0D1520", "#CEE7FD", MENLO, "Menlo"),
    Theme("Ivory Paper", "#FFF9EB", "#302C26", "Georgia,serif", "Georgia"),
    Theme("Vintage Ribbon", "#E8D5AF", "#432E21", TYPEWRITER, "American Typewriter"),
    Theme("Blue Carbon", "#E6EEF1", "#18385C", COURIER, "Courier"),
    Theme("Rose Letter", "#F7E6E0", "#502F38", BASKERVILLE, "Baskerville"),
    Theme("Midnight Press", "#211B18", "#F5DDB7", TYPEWRITER, "American Typewriter"),
    Theme("Surya (Sun)", "#4A0713", "#FFD27A", BASKERVILLE, "Baskerville"),
    Theme("Chandra (Moon)", "#141B33", "#EEF1FA", "Palatino,Georgia,serif", "Palatino"),
    Theme("Mangala (Mars)", "#5A160A", "#FFD0B0", TYPEWRITER, "American Typewriter"),
    Theme("Budha (Mercury)", "#04362C", "#B9F7CF", MENLO, "Menlo"),
    Theme("Guru (Jupiter)", "#5A3300", "#FFDF5E", "Georgia,serif", "Georgia"),
    Theme("Shukra (Venus)", "#4A0A44", "#FFD3F1", BASKERVILLE, "Baskerville"),
    Theme("Shani (Saturn)", "#0B1A66", "#D3DFFF", COURIER, "Courier"),
    Theme("Rahu (North Node)", "#26104A", "#FFB95C", MONACO, "Monaco"),
    Theme("Ketu (South Node)", "#2F4208", "#F6EE8E", TYPEWRITER, "American Typewriter"),
]
KEYBOARDS = [
    "Office Keyboard", "Typewriter", "Terminal", "Laptop Keys", "Alpaca", "Cherry KC 1000", "Cherry MX Black",
    "Cherry MX Blue", "Cherry MX Brown", "Gateron Black Ink", "Gateron Red Ink", "Kailh Box Navy", "NovelKeys Cream",
    "Topre", "Turquoise Tealios",
]
KEYBOARDS_WITH_A_NOTE = {"Office Keyboard", "Typewriter", "Terminal", "Laptop Keys", "Cherry KC 1000"}
# (key the script plays, what is printed on it, what a screen reader says)
PLAYABLE_KEYS = [
    ("a", "a", "A"), ("s", "s", "S"), ("d", "d", "D"),
    (" ", "space", "Space"), ("Enter", "↵", "Return"), ("Backspace", "⌫", "Backspace"),
]
HIGHLIGHTERS = {"Lagoon": "#56C8DB", "Rose": "#F38FBA", "Honey": "#FFCA46", "Sage": "#83C798", "Lavender": "#B49AEC"}
VOLUMES = "100%, 75%, 50%, 25%, 0%"
SCENES = [  # the app's own prompts, from Sources/WritingRoom.swift
    "Show attraction through one colour and one involuntary gesture. Never name the feeling.",
    "Let a familiar room feel strange through a single sound. Leave its source unseen.",
    "Write a farewell using only practical advice. Let one detail betray the speaker.",
    "Give a character a secret that changes how they handle an ordinary object.",
    "Make two people disagree about the weather while they discuss something else.",
    "Describe a moment of relief without using the words calm, safe or happy.",
]

# The keyboard on the shortcuts page. "⇧*2.3" is a key 2.3 times as wide as a letter.
KEYBOARD_ROWS = [
    ["`", *"1234567890-=", "⌫*1.6"],
    ["⇥*1.5", *"QWERTYUIOP[]\\"],
    ["⇪*1.8", *"ASDFGHJKL;'", "↵*1.8"],
    ["⇧*2.3", *"ZXCVBNM,./", "⇧*2.3"],
]
COMMAND_KEYS = {
    "1": "Green", "2": "Amber", "3": "Moonlight", "4": "Ivory", "5": "Ribbon", "6": "Carbon", "7": "Rose",
    "8": "Midnight", "-": "Smaller", "=": "Larger", "Q": "Quit", "W": "Close", "T": "Scrolling", "O": "Import",
    "A": "Select All", "S": "Save", "Z": "Undo", "X": "Cut", "C": "Copy", "V": "Paste", "N": "New Page", "/": "Menu",
}
LONGEST_FULL_SIZE_LABEL = 7
JOURNAL_SHORTCUTS = [
    ("New Page", "⌘ N"), ("Import Page…", "⌘ O"), ("Save", "⌘ S"), ("Export Page…", "⇧ ⌘ S"),
    ("Tuck a Thought Away…", "⇧ ⌘ P"), ("Leave a Thread…", "⇧ ⌘ T"), ("Turn the Page Over", "⇧ ⌘ B"),
    ("Lift to the Front", "⇧ ⌘ L"), ("Close", "⌘ W"),
]
EDIT_SHORTCUTS = [
    ("Undo", "⌘ Z"), ("Redo", "⇧ ⌘ Z"), ("Cut", "⌘ X"), ("Copy", "⌘ C"), ("Paste", "⌘ V"), ("Select All", "⌘ A"),
]
VIEW_SHORTCUTS = [
    ("Full Screen", "⌃ ⌘ F"), ("Typewriter Scrolling", "⌘ T"), ("Larger Text", "⌘ ="), ("Smaller Text", "⌘ -"),
    ("Vintage Initial", ""), ("Auto-capitalize First Letter", ""), ("Planets Move as You Type", ""),
]


# Pieces of a page. An argument called `name` or `names` is an entry in copy.json.

def section(anchor, name, *body, wide=False):
    layout = "sec wide" if wide else "sec"
    return f'<section class="{layout}" id="{anchor}"><h2>{words(name)}</h2><div>{"".join(body)}</div></section>\n'


def app_section(title, *body):
    """A section whose heading is the app's own name for the thing."""
    return f'<section class="sec" id="{slug(title)}"><h2>{title}</h2><div>{"".join(body)}</div></section>\n'


def paragraphs(*names):
    return "".join(f"<p>{words(name)}</p>" for name in names)


def numbered(prefix, count):
    """The entries prefix.1, prefix.2 and so on."""
    return [words(f"{prefix}.{number}") for number in range(1, count + 1)]


def bullets(items):
    return "<ul>" + "".join(f"<li>{item}</li>" for item in items) + "</ul>"


def steps(items):
    return '<ol class="steps">' + "".join(f"<li>{item}</li>" for item in items) + "</ol>"


def table(headings, rows):
    top = "".join(f'<th scope="col">{words("col." + heading)}</th>' for heading in headings)
    body = "".join("<tr>" + "".join(f"<td>{cell}</td>" for cell in row) + "</tr>" for row in rows)
    return f"<table><thead><tr>{top}</tr></thead><tbody>{body}</tbody></table>"


def picture(file, caption="", height=1113):
    figcaption = f"<figcaption>{words(caption)}</figcaption>" if caption else ""
    return (f'<figure><img src="assets/img/{file}.webp" width="1800" height="{height}" loading="lazy" alt="">'
            f"{figcaption}</figure>")


def silent_clip(name, label, height):
    return (f'<video data-clip src="assets/clips/{name}.mp4" poster="assets/clips/{name}.webp" width="1280"'
            f' height="{height}" muted loop playsinline preload="none" aria-label="{html.escape(label)}"></video>')


def clip_figure(name, label):
    return f"<figure>{silent_clip(name, label, 682)}</figure>"


def film(file, anchor, title, text):
    return f'''<section class="sec film" id="{anchor}"><div class="say"><h2>{title}</h2><p>{text}</p>
</div>
<div class="player"><video controls playsinline preload="metadata" width="1920" height="1080"\
 poster="assets/{file}.jpg" aria-label="{html.escape(title)}"><source src="assets/{file}.mp4" type="video/mp4"></video>\
<button type="button" hidden>Play</button></div></section>
'''


def write(file, key, *body, **options):
    write_page(file, plain_words(key + ".title"), words(key + ".lede"), plain_words(key + ".desc"), "".join(body),
               **options)


# The pages, in the order of the chapter list.

def welcome():
    links = ["pages-and-titles.html", "writing-tools.html", "shortcuts.html", "privacy-and-files.html", "faq.html"]
    write("welcome.html", "welcome",
          section("your-first-five-minutes", "welcome.first.h", steps(numbered("welcome.first", 4))),
          film("walkthrough", "watch-the-tour", words("welcome.film.h"), words("welcome.film.p")),
          section("what-you-get", "welcome.get.h", bullets(numbered("welcome.get", 7)),
                  picture("hero-terminal", "welcome.get.cap")),
          section("find-your-way", "welcome.find.h",
                  bullets(f'<a href="{link}">{words(f"welcome.find.{number}")}</a>'
                          for number, link in enumerate(links, 1))))


def getting_started():
    commands = (f'<div class="path"><span>{words("start.src.get")}</span>git clone {REPO}.git<br>cd spillbook'
                f'<span>{words("start.src.build")}</span>scripts/build.sh'
                f'<span>{words("start.src.test")}</span>scripts/test.sh</div>')
    write("getting-started.html", "start",
          section("download-and-open", "start.dl.h",
                  f'<p><a class="btn" href="{DOWNLOAD}">{words("start.dl.button")}</a></p>',
                  paragraphs("start.dl.needs"), steps(numbered("open", 4)), paragraphs("open.why")),
          section("write-your-first-page", "start.first.h", steps(numbered("start.first", 4))),
          section("make-it-yours", "start.yours.h", bullets(numbered("start.yours", 3)),
                  paragraphs("start.yours.close")),
          section("coming-from-clack", "start.clack.h", paragraphs("start.clack.p")),
          section("build-it-from-source", "start.src.h", paragraphs("start.src.need"), commands,
                  paragraphs("start.src.done")))


def pages_and_titles():
    choices = dict(slash_items.GROUPS)
    page_styles = ["Font", "Title Divider", "Chapter Ornament", "Paper Texture", "Poetry", "Signature"]
    inks = " ".join(f'<mark style="background:{colour}">{ink}</mark>' for ink, colour in HIGHLIGHTERS.items())
    write("pages-and-titles.html", "pages",
          section("add-a-page", "pages.add.h", paragraphs("pages.add.p")),
          section("name-a-page", "pages.name.h", paragraphs("pages.name.p", "pages.name.same")),
          section("switch-pages", "pages.switch.h", paragraphs("pages.switch.p")),
          section("hidden-controls", "pages.fade.h", paragraphs("pages.fade.p")),
          section("typewriter-scrolling", "pages.type.h", paragraphs("pages.type.p"),
                  picture("hero-long", "pages.type.cap", height=1153)),
          section("style-one-page", "pages.style.h", paragraphs("pages.style.p"),
                  table(["setting", "choices"], [[style, ", ".join(choices[style])] for style in page_styles]),
                  paragraphs("pages.style.both"), picture("hero-poem", "pages.style.cap")),
          section("large-first-letters", "pages.init.h", f'<p class="initial">{words("pages.init.demo")}</p>',
                  steps(numbered("pages.init", 3)), paragraphs("pages.init.note")),
          section("highlights", "pages.hl.h", f"<p>{inks}</p>", paragraphs("pages.hl.p", "pages.hl.keep"),
                  picture("hero-highlights")),
          section("spelling-and-capitals", "pages.spell.h", paragraphs("pages.spell.p", "pages.spell.cap")))


def menu_tiles(submenu, choices):
    """A picture of every choice in one menu. The first level also has a line about each."""
    tiles = ""
    for choice in choices:
        about = f"<p>{words('slash.i.' + slug(choice))}</p>" if submenu is None else ""
        tiles += (f'<li data-item="{html.escape(choice)}">'
                  f'<img src="assets/img/slash/{slash_items.picture_name(submenu, choice)}.webp"'
                  f' width="900" height="562" loading="lazy" alt=""><h3>{html.escape(choice)}</h3>{about}</li>')
    return f'<ul class="picks">{tiles}</ul>'


def slash_menu():
    in_app = slash_items.check()
    body = section("open-it", "slash.open.h", paragraphs("slash.open.p", "slash.open.count"),
                   '<figure><img src="assets/img/slash-menu.webp" width="1600" height="1077" alt="">'
                   f'<figcaption>{words("slash.open.cap")}</figcaption></figure>')
    for submenu, choices in slash_items.GROUPS:
        tiles = menu_tiles(submenu, choices)
        if submenu is None:
            body += section("insert-something", "slash.first.h", paragraphs("slash.first.p"), tiles,
                            paragraphs("slash.first.note"))
        else:
            body += app_section(submenu, paragraphs("slash." + slug(submenu)), tiles)
    shown = body.count("data-item=")
    if shown != in_app:
        raise SystemExit(f"slash-menu.html shows {shown} choices, the app has {in_app}")
    write("slash-menu.html", "slash", body, styles=["slash.css"])


def writing_tools():
    scene_model = ('<div class="model"><p class="out" id="scene" aria-live="polite"'
                   f' style="margin:0 0 1rem;min-height:3.3em">{SCENES[4]}</p>'
                   '<button class="btn plain small" id="shuffle" type="button">Shuffle</button></div>'
                   f'<script type="application/json" id="scenes">{json.dumps(SCENES)}</script>')
    draft_model = (f'<div class="model"><label class="vh" for="draft">{words("tools.er.try")}</label>'
                   f'<textarea id="draft" spellcheck="false">{words("tools.er.sample")}</textarea>'
                   '<h3 style="margin-top:1rem">Echoes</h3><p class="out" id="echo" style="margin-top:.3rem"></p>'
                   '<h3 style="margin-top:1rem">Rhythm</h3><ul class="bars" id="bars"></ul></div>')
    write("writing-tools.html", "tools",
          section("open-the-writing-room", "tools.open.h", paragraphs("tools.open.p")),
          app_section("Scene Roulette", paragraphs("tools.scene.p"), scene_model),
          section("echoes-and-rhythm", "tools.er.h", paragraphs("tools.echo.p", "tools.rhythm.p", "tools.er.try"),
                  draft_model),
          app_section("Time Capsule", paragraphs("tools.time.p")),
          app_section("Read Aloud", paragraphs("tools.read.p")))


def stray_thoughts():
    write("stray-thoughts.html", "stray",
          section("pocket", "stray.pocket.h", paragraphs("pocket.long", "pocket.keep"),
                  clip_figure("pocket", "A thought going into the pocket")),
          section("the-back-of-the-page", "stray.back.h", paragraphs("back.short", "back.long", "back.lift"),
                  clip_figure("back", "Turning a page over and lifting a line")),
          section("leave-a-thread", "stray.thread.h", paragraphs("thread.short", "thread.long", "thread.gone"),
                  clip_figure("thread", "A note waiting on a page")),
          section("colours-that-mean-something", "stray.ink.h", paragraphs("ink.short", "ink.long"),
                  clip_figure("meanings", "Reading every line in one colour")))


def theme_shortcut(number):
    return f"⌘ {number}" if number <= 8 else f"⌥ ⌘ {number - 8}"


def theme_note(anchor, name, paper, ink, *lines):
    """A panel of words between the theme cards."""
    return (f'<section class="theme" id="{anchor}" style="--bg:{paper};--fg:{ink};--ff:var(--type)">'
            f'<div><h2>{words(name)}</h2></div><div style="--ff:var(--read)">{paragraphs(*lines)}</div></section>\n')


def theme_card(number, theme):
    return (f'<article class="theme" id="{slug(theme.name)}"'
            f' style="--bg:{theme.paper};--fg:{theme.ink};--ff:{html.escape(theme.font_stack)}">'
            f'<div><h2>{theme.name}</h2><p>{words(f"themes.{number}")} {words("themes.font")} {theme.font}.</p>'
            f"<p>{key_caps(theme_shortcut(number))}</p></div>"
            f'{silent_clip(f"theme-{slug(theme.name)}", theme.name, 722)}</article>\n')


def themes():
    write("themes.html", "themes",
          theme_note("how-themes-work", "themes.how.h", "#fff", "#1C0846", "themes.how.p", "themes.how.one"),
          theme_note("planets", "themes.planets.h", "#2A0B66", "#fff", "planets.line", "planets.fade", "planets.off"),
          *(theme_card(number, theme) for number, theme in enumerate(THEMES, 1)),
          layout="gallery")


def playable_keyboard(name):
    about = f"<p>{words('sounds.p.' + slug(name))}</p>" if name in KEYBOARDS_WITH_A_NOTE else ""
    keys = "".join(f'<button class="{"key sp" if key == " " else "key"}" type="button" data-k="{key}"'
                   f' aria-label="{spoken}, {name}">{label}</button>' for key, label, spoken in PLAYABLE_KEYS)
    return (f'<li data-pack="{name}"><div><h3>{name}</h3>{about}</div><div class="row">'
            f'<button class="key go" type="button" aria-label="Play {name}">Play</button>{keys}</div></li>')


def sounds():
    sound_on, sound_off = html.escape(plain_words("sounds.on")), html.escape(plain_words("sounds.off"))
    mute = ('<button class="btn plain small" id="hush" type="button" aria-pressed="false"'
            f' data-on="{sound_on}" data-off="{sound_off}">{sound_on}</button>')
    boards = "".join(playable_keyboard(name) for name in KEYBOARDS)
    write("sounds.html", "sounds",
          section("play-the-keyboards", "sounds.play.h",
                  f'<p style="max-width:none">{mute} {words("sounds.play.p")}</p><ul class="boards">{boards}</ul>',
                  wide=True),
          section("choose-one", "sounds.choose.h", paragraphs("sounds.choose.p", "sounds.choose.up")),
          section("natural-or-original", "sounds.feel.h", paragraphs("sounds.feel.p"),
                  table(["feel", "hear"], [
                      ["Natural", words("sounds.feel.nat")],
                      ["Original", words("sounds.feel.orig")],
                  ])),
          section("only-full-stops-and-return", "sounds.stops.h", paragraphs("stops.short")),
          section("volume", "sounds.vol.h", paragraphs("sounds.vol.p")),
          section("backspace", "sounds.back.h",
                  table(["setting", "choices"], [
                      ["Distinct Backspace", words("sounds.back.on")],
                      ["Backspace Sound", words("sounds.back.any")],
                      ["Backspace Volume", VOLUMES],
                  ])),
          section("mouse", "sounds.mouse.h",
                  table(["setting", "choices"], [
                      ["Mouse Clicks", words("sounds.mouse.on")],
                      ["Mouse Tone", "Classic, Soft, Deep"],
                      ["Mouse Volume", VOLUMES],
                  ])),
          section("sound-credits", "sounds.credit.h", paragraphs("sounds.credit.p")))


def drawn_key(key):
    symbol, _, width = key.partition("*")
    used = " class=use" if symbol in COMMAND_KEYS else ""
    wide = f" style=--w:{width}" if width else ""
    label = COMMAND_KEYS.get(symbol, "")
    if label:
        small = " style=font-size:.58rem" if len(label) > LONGEST_FULL_SIZE_LABEL else ""
        label = f"<small{small}>{label}</small>"
    return f"<span{used}{wide}>{symbol}{label}</span>"


def drawn_keyboard():
    rows = "".join("<div>" + "".join(drawn_key(key) for key in row) + "</div>" for row in KEYBOARD_ROWS)
    command = f'<span class="mod" style="--w:1.5">⌘<small>{words("keys.hold")}</small></span>'
    space = '<span style="--w:6"></span>'
    return rows + f"<div><span>⌃</span><span>⌥</span>{command}{space}{command}<span>⌥</span></div>"


def shortcut_list(title, shortcuts):
    rows = [[action, key_caps(shortcut) if shortcut else words("keys.none")] for action, shortcut in shortcuts]
    return f"<div><h2>{title}</h2>{table(['action', 'keys'], rows)}</div>"


def shortcuts():
    theme_shortcuts = [(theme.name, theme_shortcut(number)) for number, theme in enumerate(THEMES, 1)]
    writing_shortcuts = [(words("keys.slash1"), "/"), (words("keys.slash2"), "⌘ /"), ("Quit Spillbook", "⌘ Q")]
    write("shortcuts.html", "keys",
          section("hold-command-and-press", "keys.board.h",
                  f'<div class="board" role="img" aria-label="{html.escape(plain_words("keys.board.h"))}">'
                  f"{drawn_keyboard()}</div>",
                  '<p class="noprint"><button class="btn plain small" id="print" type="button">'
                  f'{words("keys.print")}</button></p>', wide=True),
          f'<section class="sec wide" id="every-shortcut"><h2>{words("keys.all.h")}</h2><div class="lists">',
          shortcut_list("Journal", JOURNAL_SHORTCUTS),
          shortcut_list("Edit", EDIT_SHORTCUTS),
          shortcut_list("View", VIEW_SHORTCUTS),
          shortcut_list("Themes", theme_shortcuts),
          shortcut_list(words("keys.writing.h"), writing_shortcuts),
          f'<div><h2>{words("keys.good.h")}</h2>{paragraphs("keys.good.size", "keys.good.sound")}</div>',
          "</div></section>")


def privacy():
    on_your_mac = (f'<div class="mac"><b>{words("privacy.mac")}</b><div>'
                   f'<div><b>{words("privacy.files")}</b>{paragraphs("privacy.files.p")}</div>'
                   f'<div><b>{words("privacy.set")}</b>'
                   f'{paragraphs(*(f"privacy.set.{number}" for number in range(1, 5)))}</div></div></div>')
    folders = (f'<div class="path"><span>{words("privacy.path1")}</span>'
               "~/Library/Application Support/Spillbook/Drafts/"
               f'<span>{words("privacy.path2")}</span>~/Library/Application Support/Spillbook/Page titles.json</div>')
    write("privacy-and-files.html", "privacy",
          section("what-gets-sent", "privacy.sent.h", paragraphs("privacy.sent.p", "privacy.sent.mac")),
          section("where-your-writing-is", "privacy.where.h", on_your_mac, folders,
                  paragraphs("privacy.where.p", "privacy.where.copy")),
          section("when-it-saves", "privacy.save.h", paragraphs("privacy.save.p")),
          section("take-your-writing-out", "privacy.out.h", paragraphs("privacy.out.p", "privacy.in.p")),
          section("this-website", "privacy.site.h", paragraphs("privacy.site.p")))


def questions():
    why_the_warning = (paragraphs("open.why")
                       + f'<p><a href="getting-started.html#download-and-open">{words("faq.1.link")}</a></p>')
    write("faq.html", "faq",
          section("question-1", "faq.1.q", why_the_warning),
          *(section(f"question-{number}", f"faq.{number}.q", paragraphs(f"faq.{number}.a"))
            for number in range(2, 12)))


def write_all():
    for write_one in (welcome, getting_started, pages_and_titles, slash_menu, writing_tools, stray_thoughts,
                      themes, sounds, shortcuts, privacy, questions):
        write_one()
