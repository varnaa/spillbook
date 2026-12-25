"""Writes the website pages into docs/. Run: python3 tools/docs/build_pages.py

The published files in docs/ are plain HTML and need no build step to serve.
"""
import html, json, pathlib, re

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
    ("Start", [("welcome.html", "Welcome"), ("getting-started.html", "Getting started")]),
    ("Write", [("pages-and-titles.html", "Pages and titles"), ("slash-menu.html", "The slash menu"),
               ("writing-tools.html", "Writing tools")]),
    ("Look and sound", [("themes.html", "Themes"), ("sounds.html", "Sounds")]),
    ("Look it up", [("shortcuts.html", "Keyboard shortcuts"), ("privacy-and-files.html", "Privacy and files"),
                    ("faq.html", "Questions")]),
]
ORDER = [p for _, group in NAV for p in group]


def keys(text):
    names = {"⌘": "Command", "⇧": "Shift", "⌃": "Control", "=": "equals", "-": "minus", "/": "slash"}
    spoken = " ".join(names.get(k, k) for k in text.split())
    return f'<span role="img" aria-label="{spoken}">' + "".join(f"<kbd>{k}</kbd>" for k in text.split()) + "</span>"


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
<meta name="theme-color" content="#FFFFFF">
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
</head>
'''


def bar(current):
    def link(file, text, cls=""):
        here = ' aria-current="page"' if current == file else ""
        return f'<a href="{file}"{cls}{here}>{text}</a>'
    return f'''<a class="skip" href="#main">Skip to the page</a>
<header class="bar"><a class="logo" href="index.html"><img src="assets/logo.svg" width="217" height="46" alt="Spillbook, home"></a>
<nav aria-label="Site">{link("welcome.html", "Docs", ' class="keep"')}{link("sounds.html", "Sounds")}{link("themes.html", "Themes")}<a href="{REPO}">Source</a></nav>
<a class="btn small" href="{DMG}">Download</a></header>
'''


FOOT = f'''<footer><img src="assets/logo.svg" width="160" height="34" alt="Spillbook"><span>Free, under GPL-3.0</span>
<a href="{REPO}">Source code</a><a href="{REPO}/issues">Report a problem</a><span>Made by <a href="https://houseofvarnaa.com">Varnaa</a></span></footer>
'''


def page(file, title, lede, caps, body, description):
    side = "".join(f"<b>{g}</b>" + "".join(
        f'<a href="{u}"' + (' aria-current="page"' if u == file else "") + f">{t}</a>" for u, t in items) for g, items in NAV)
    heads = re.findall(r'<(?:section|article)[^>]* id="([^"]+)"[^>]*>.*?<h2>(.*?)</h2>', body, re.S)
    toc = "".join(f'<a href="#{i}">{re.sub("<.*?>", "", t)}</a>' for i, t in heads)
    at = [u for u, _ in ORDER].index(file)
    turn = ""
    if at:
        turn += f'<a href="{ORDER[at-1][0]}"><small>Previous</small>{ORDER[at-1][1]}</a>'
    if at + 1 < len(ORDER):
        turn += f'<a href="{ORDER[at+1][0]}"><small>Next</small>{ORDER[at+1][1]}</a>'
    else:
        turn += '<a href="index.html"><small>Back to the front</small>Type on the live page</a>'
    spill = "".join(f'<span class="cap {c}"><span>{k}</span></span>' for c, k in zip("grb", caps))
    (DOCS / file).write_text(head(file, f"{title} | Spillbook", description) + f'''<body>
{bar(file)}<div class="docs"><nav class="side" aria-label="Docs"><button class="menu" aria-expanded="false" aria-controls="chapters">All docs pages <kbd>☰</kbd></button><div id="chapters">{side}</div></nav>
<main id="main"><header class="head dark"><div><h1>{title}</h1><p>{lede}</p></div><div class="spill" aria-hidden="true">{spill}</div></header>
<nav class="toc" aria-label="On this page"><b>On this page</b>{toc}</nav>
<div class="{"gallery" if file == "themes.html" else "body"}">
{body}</div>
<nav class="turn" aria-label="Previous and next page">{turn}</nav></main></div>
{FOOT}<script src="assets/site.js"></script>
</body></html>
''')


OPEN_STEPS = steps([
    "Open the download and drag Spillbook into Applications.",
    "Open Spillbook. macOS blocks it. Click <strong>Done</strong>.",
    "Open <strong>System Settings</strong>, then <strong>Privacy &amp; Security</strong>. Scroll down to Security.",
    "Next to the message about Spillbook, click <strong>Open Anyway</strong>. Confirm with your password or Touch ID.",
])
WHY = "<p>macOS blocks the first open because Spillbook isn't signed with an Apple developer account. You allow it once. After that it opens like any other app.</p>"


def film(name, title, text, cls, anchor):
    return f'''<section class="{cls} film" id="{anchor}"><div class="say"><h2>{title}</h2><p>{text}</p>
<p class="act"><button class="btn loud" type="button">Play with sound</button><button class="btn plain hold" type="button" aria-label="Pause the film">Pause</button></p></div>
<div><video controls playsinline preload="metadata" width="1920" height="1080" poster="assets/{name}.jpg" aria-label="{title}"><source src="assets/{name}.mp4" type="video/mp4"></video></div></section>
'''


def front():
    swatches = "".join(
        f'<button type="button" style="background:{bg};color:{fg};font-family:{html.escape(ff)}" aria-pressed="{"true" if i == 0 else "false"}" aria-label="{n}" title="{n}">a</button>'
        for i, (n, bg, fg, ff, _, _) in enumerate(THEMES))
    options = "".join(f"<option>{n}</option>" for n, _ in PACKS)
    themes = json.dumps([{"name": t[0], "bg": t[1], "fg": t[2], "font": t[3]} for t in THEMES])
    docs = {
        "getting-started.html": "Download it, open it, write a first page.",
        "pages-and-titles.html": "Name, switch and style your pages.",
        "slash-menu.html": "Quotes, rules and every page style, behind one key.",
        "writing-tools.html": "Five small tools. Try three of them on the page.",
        "themes.html": "All eight, each in its own colours and font.",
        "sounds.html": "Play all fifteen keyboards.",
        "shortcuts.html": "Every shortcut on one sheet you can print.",
        "privacy-and-files.html": "Where your writing lives, and what gets sent.",
        "faq.html": "Short answers to common questions.",
    }
    names = dict(ORDER)
    index = "".join(f'<a href="{u}"><strong>{names[u]}</strong>{d}</a>' for u, d in docs.items())
    keyrows = "".join(f"<li><div>{k}</div><p>{t}</p></li>" for k, t in [
        (keys("/"), 'Opens the <a href="slash-menu.html">slash menu</a> at the start of a line: pull quotes, rules, highlighters, fonts and paper.'),
        (keys("⌘ N"), "Starts a new page. The one you were on is already saved."),
        (keys("⌘ T"), "Keeps the line you're writing near the middle of the window. It's on from the start."),
        (keys("⌘ 1") + " to " + keys("⌘ 8"), 'Changes the <a href="themes.html">theme</a>, from green terminal to rose letter paper.'),
        ('<kbd role="img" aria-label="Backspace">⌫</kbd>', "Has its own sound, so you can hear yourself change your mind."),
        ('<kbd>any letter</kbd>', "Fades the controls out. Move the pointer to the top of the window and they come back."),
    ])
    (DOCS / "index.html").write_text(head(
        "index.html", "Spillbook, a sensory writing app for Mac",
        "A sensory writing app for Mac. Spill your brains out. Free, with plain Markdown files and no internet.") + f'''<body>
{bar("index.html")}<main id="main">
<section class="desk"><canvas id="pile" aria-hidden="true"></canvas>
<div class="pitch"><h1><span>Spill your</span><span>brains out.</span></h1>
<div><p>A sensory writing app for Mac. Dump your thoughts, messy and fast, while the sounds, colours and paper keep you in it. Made for writers with ADHD, AuDHD or autism, and for anyone whose thoughts won't wait.</p>
<div class="act"><a class="btn" href="{DMG}">Download for Mac</a><small>Free. Version 1.0, for macOS 11 or later.</small></div></div></div>
<div class="tools"><label>Keyboard <select id="pack">{options}</select></label>
<fieldset class="swatches"><legend class="vh">Theme</legend>{swatches}</fieldset><span class="lab" id="theme-name" aria-live="polite">Green Terminal</span>
<div class="end"><button class="btn plain small" id="demo" type="button">Type it for me</button><button class="btn plain small" id="mute" type="button" aria-pressed="false">Sound is on</button></div></div>
<div class="sheet"><div class="dots" aria-hidden="true"><i></i><i></i><i></i></div><p class="title">Try it right here</p>
<textarea id="paper" aria-label="Live page. Type to hear the keyboard." placeholder="Click here and type something. Then type it faster." spellcheck="false" autocomplete="off" autocapitalize="sentences"></textarea></div>
<div class="under"><p>The app's own sounds and themes. What you type stays in this tab and is gone when you close it.</p><div class="meter"><span>Key volume</span><i><b id="meter"></b></i><span id="level">100%</span></div></div>
<div class="floor"></div></section>
{film("demo", "Turn your sound on.", "Type slowly and every key rings. Let it pour and it goes soft. Then the same thought, in eight moods.", "band dark", "film")}
<div class="band">
<section class="shot"><div><h2>The page takes over.</h2><p>No sidebar and no word count. The controls fade while you write. Your page saves after every change.</p></div><img src="assets/img/hero-long.webp" width="1800" height="1153" alt="A long page called The Night Market in the Moonlight theme, pale blue text on navy with nothing else on screen"></section>
<section class="shot"><div><h2>Dress it up when you feel like it.</h2><p>Gold initials, chapter ornaments, paper textures. Each page keeps its own.</p></div><img src="assets/img/hero-midnight.webp" width="1800" height="1113" loading="lazy" alt="A page called Chapter One in the Midnight Press theme, with a large gold first letter and a Victorian ornament under the title"></section>
<section class="shot"><div><h2>Mark the good bits.</h2><p>Five highlighter colours. They stay with your words while you edit around them.</p></div><img src="assets/img/hero-highlights.webp" width="1800" height="1113" loading="lazy" alt="A page called Second draft in the Ivory Paper theme with yellow, pink, green and blue highlights"></section>
</div>
<section class="band" style="padding-top:0"><h2>What the keys do</h2><ul class="keys">{keyrows}</ul></section>
<section class="band private" aria-label="Privacy"><p>Your pages are plain Markdown files on your own Mac, and the app never connects to the internet.</p><a href="privacy-and-files.html">See where your files are kept</a></section>
<section class="band dark" id="download"><div class="get"><div><h2>Get Spillbook</h2><p>Free and open source, under GPL-3.0. Version 1.0 runs on macOS 11 or later, on Apple silicon and Intel Macs.</p>
<p style="margin:1.8rem 0"><a class="btn" href="{DMG}">Download Spillbook 1.0</a></p><p><a href="{REPO}">Read the source on GitHub</a></p><p>Inspired in part by <a href="https://writingexamples.com/">Writing Examples</a>. Thank you to my friend Aachman for introducing me to it. He is building <a href="https://dreamywriting.com/">Dreamy</a>. If you want a proper writing tool, check it out.</p></div>
<div><h3>The first time you open it</h3>{WHY}{OPEN_STEPS}</div></div></section>
<section class="band"><h2>Read the docs</h2><div class="index">{index}</div></section>
</main>
{FOOT}<script>window.SPILL_THEMES={themes}</script><script src="assets/site.js"></script>
</body></html>
''')


def docs():
    page("welcome.html", "Welcome",
         "A sensory writing app for Mac. Spill your brains out. The screen stays clear while you type, and your pages are plain files on your Mac.",
         "hi!",
         sec("Your first five minutes", steps([
             '<a href="getting-started.html">Download and open Spillbook</a>, then type anything.',
             'Pick a keyboard from the <strong>Sound</strong> menu. You can <a href="sounds.html">play all fifteen here</a> first.',
             "Press " + keys("⌘ 1") + " to " + keys("⌘ 8") + ' to try the <a href="themes.html">themes</a>.',
             'Type <kbd>/</kbd> at the start of a line to open the <a href="slash-menu.html">slash menu</a>.']))
         + film("walkthrough", "Watch the tour", "The whole app in 79 seconds.", "sec", "watch-the-tour")
         + sec("What you get", shot("hero-terminal", "A page called A glass of water in the Green Terminal theme", "The Green Terminal theme, which you see the first time you open the app.")
               + '''<ul style="margin-top:1.4rem"><li><strong>Fifteen keyboards</strong> that ring when you go slowly and soften when you let it pour. Backspace has its own sound.</li>
<li><strong>Eight themes</strong>, from green terminal to rose letter paper.</li>
<li><strong>One page, one title.</strong> Pages save as you type.</li>
<li><strong>Controls that fade</strong> while you write and return when you move the pointer to the top.</li>
<li><strong>Styles for each page:</strong> font, title ornament, paper texture, large first letters and highlights.</li>
<li><strong>Spelling fixed as you type</strong>, with no red underlines.</li>
<li><strong>Five writing tools</strong> in the Writing Room, all offline.</li></ul>''')
         + sec("Find your way", table(["You want to", "Go to"], [
             ["Name, switch and style pages", '<a href="pages-and-titles.html">Pages and titles</a>'],
             ["Find a prompt, or spot words you repeat", '<a href="writing-tools.html">Writing tools</a>'],
             ["Print the shortcuts", '<a href="shortcuts.html">Keyboard shortcuts</a>'],
             ["Know where your writing is kept", '<a href="privacy-and-files.html">Privacy and files</a>'],
             ["Fix something odd", '<a href="faq.html">Questions</a>']])),
         "Start here: what Spillbook does and where to find everything in the docs.")

    page("getting-started.html", "Getting started",
         "Download Spillbook, tell macOS you trust it, and write your first page.", ["↓", "⌘", "N"],
         sec("Download and open", f'<p><a class="btn" href="{DMG}">Download Spillbook 1.0</a></p><p>It needs macOS 11 or later and runs on Apple silicon and Intel Macs.</p>{OPEN_STEPS}{WHY}')
         + sec("Write your first page", steps([
             "Click <strong>New Page</strong>, or press " + keys("⌘ N") + '. The cursor lands in the title, where it says "Page title".',
             "Type a title and press Return. Click the page and start writing. Spillbook saves after every change.",
             "Watch the page picker fade as you type. Move the pointer to the top of the window to bring it back.",
             'Type <kbd>/</kbd> at the start of a line to try the <a href="slash-menu.html">slash menu</a>.']))
         + sec("Make it yours", "<ul><li>Press " + keys("⌘ 1") + " to " + keys("⌘ 8") + " to change the theme.</li><li>Press " + keys("⌘ =") + " for larger text and " + keys("⌘ -")
               + ''' for smaller.</li><li>Choose a keyboard in the <strong>Sound</strong> menu. Choose <strong>Preview Sound</strong> to hear it.</li></ul>
<p>Close the window to quit. Your page is already saved.</p>''')
         + sec("Coming from Clack", "<p>Spillbook is the new name for Clack. The first time you open Spillbook, it copies your pages, titles and settings over. The originals stay where they were, and Clack still works.</p>")
         + sec("Build it from source", '<p>You need the Xcode command line tools. If you don\'t have them, run <code>xcode-select --install</code> in Terminal.</p>'
               + f'<div class="path"><span>Get the code</span>git clone {REPO}.git<br>cd spillbook<span>Build the app</span>scripts/build.sh<span>Run the tests</span>scripts/test.sh</div>'
               + "<p>The finished app is <code>build/Spillbook.app</code>. Drag it into Applications to keep it.</p>"),
         "Download Spillbook for Mac, get past the first-open warning, and write your first page.")

    page("pages-and-titles.html", "Pages and titles",
         "Each page has one title and one body. Pages save themselves, so you can just write.", ["A", "b", "c"],
         sec("Add a page", "<p>Click <strong>New Page</strong> or press " + keys("⌘ N") + '. Spillbook saves the page you were on, opens a blank one called "Untitled" and puts the cursor in the title.</p>')
         + sec("Name a page", '<p>The title sits in the middle at the top, like a chapter heading. Click it, type, and press Return. The page picker shows the same title.</p><p>Two pages can share a title. The picker numbers them: "Morning" and "Morning (2)".</p>')
         + sec("Switch pages", '<p>Use the page picker at the top left. The page you changed last comes first. Switching pages saves the one you leave, and stops Read Aloud.</p>')
         + sec("Hidden controls", "<p>The picker and the New Page button fade out when you type. Move the pointer to the top of the window to bring them back.</p>")
         + sec("Typewriter scrolling", "<p>The line you're writing stays near the middle of the window. It's on from the start. Turn it off in the <strong>View</strong> menu or press " + keys("⌘ T") + ".</p>"
               + shot("hero-long", "A long page in the Moonlight theme"))
         + sec("Style one page", '<p>These settings belong to the page you\'re on. You\'ll find them in the <a href="slash-menu.html">slash menu</a>.</p>'
               + table(["Setting", "Choices"], [
                   ["Font", "Theme Default, American Typewriter, Georgia, Baskerville, Courier, Menlo, Palatino, Helvetica Neue"],
                   ["Title Divider", "None, Fleuron ── ❦ ──, Diamond ── ◇ ──, Floral ❧ ─ ❧, Stars · ✦ ·"],
                   ["Chapter Ornament", "None, Botanical, Celestial, Victorian"],
                   ["Paper Texture", "None, Parchment, Aged Ivory, Linen, Faded Stationery"],
                   ["Poetry", "Off, Centered"], ["Signature", "Off, Cursive Paragraph"]])
               + "<p>The divider and the chapter ornament share the space under the title. If you pick both, the chapter ornament shows.</p>"
               + shot("hero-poem", "A centred poem called Small Hours in the Rose Letter theme, signed in a cursive hand", "Centered poetry, a fleuron divider and a cursive signature."))
         + sec("Large first letters", '<p class="initial">A vintage initial makes the first letter of a paragraph large and bold, like this one.</p>' + steps([
             "Click in the paragraph.",
             "Choose <strong>Vintage Initial</strong> in the View menu, or <strong>Add Vintage Initial</strong> in the slash menu.",
             "For colour, open <strong>Illuminated Initial</strong> in the slash menu and choose <strong>Gold</strong> or <strong>Ruby</strong>. <strong>Standard</strong> uses the text colour."])
               + "<p>Each paragraph keeps its own setting. Choosing Gold or Ruby also turns the initial on.</p>")
         + sec("Highlights", "<p>" + " ".join(f'<mark style="background:{c}">{n}</mark>' for n, c in [("Lagoon", "#56C8DB"), ("Rose", "#F38FBA"), ("Honey", "#FFCA46"), ("Sage", "#83C798"), ("Lavender", "#B49AEC")])
               + '</p><p>Select some text, open the slash menu and choose <strong>Highlighter</strong>. With nothing selected, it highlights the whole paragraph. <strong>Remove Highlight</strong> clears it.</p>'
               + "<p>Highlights move with your text as you edit and are still there when you reopen the app. They're kept in the app's settings. A copy of the Markdown file won't have them.</p>"
               + shot("hero-highlights", "Four highlight colours on a page in the Ivory Paper theme"))
         + sec("Spelling and capitals", "<p>Spillbook corrects spelling as you type and draws no red underlines. Press " + keys("⌘ Z") + " to undo a correction. Grammar checking is off.</p><p><strong>Auto-capitalize First Letter</strong>, in the View menu, capitalises the first letter you type on an empty page. It does nothing after that.</p>"),
         "Add, name, switch and style pages in Spillbook, with highlights, ornaments and large first letters.")

    rule = "I packed an umbrella.\n{}\nIt did not rain."
    inserts = [("Typewriter Pull Quote", "❝  Quote  ❞", 'The word "Quote" between large quote marks, selected so you can type over it'),
               ("Vintage Rule", "──────────────────", "A single line"), ("Ornamental Rule", "────── ✦ ──────", "A line with a star"),
               ("Floral Rule", "❧ ─────────── ❧", "A line between two leaves"), ("Double Rule", "══════════════════", "A double line"),
               ("Literal Slash", "/", "A plain slash")]
    items = "".join(f'<button type="button" aria-pressed="{"true" if i == 2 else "false"}" data-out="{html.escape(rule.format(o))}">{n}</button>' for i, (n, o, _) in enumerate(inserts))
    page("slash-menu.html", "The slash menu", "One key opens quotes, rules and every style for the page you're on.", ["/", "❦", "❝"],
         sec("Open it", "<p>Type <kbd>/</kbd> as the first character on a line. The menu opens at your cursor. To open it in the middle of a line, press " + keys("⌘ /") + ".</p><p>If you want a real slash at the start of a line, choose <strong>Literal Slash</strong>.</p>")
         + sec("Insert something", f'<p>Pick one to see what it types.</p><div class="slash"><div class="list">{items}</div><p class="paper" aria-live="polite">{rule.format(inserts[2][1])}</p></div>'
               + table(["Menu item", "What it types"], [[n, d] for n, _, d in inserts]) + "<p>These are ordinary characters, so they stay in your Markdown file.</p>")
         + sec("Style the page", "<p>The rest of the menu holds settings. A checkmark shows the current choice.</p>" + table(["Menu item", "What it does"], [
             ["Add Vintage Initial", 'Makes the <a href="pages-and-titles.html#large-first-letters">first letter</a> of this paragraph large'],
             ["Highlighter", 'Marks text in one of <a href="pages-and-titles.html#highlights">five colours</a>'],
             ["Typing Feel", 'Switches between <a href="sounds.html#natural-or-original">Natural and Original</a> sound'],
             ["Writing Room", 'Opens the five <a href="writing-tools.html">writing tools</a>'],
             ["Title Divider, Chapter Ornament", "Draws a small ornament under the title"],
             ["Font, Paper Texture", "Changes the look of this page only"],
             ["Illuminated Initial", "Colours the large first letter gold or ruby"]]))
         + sec("Poems and signatures", "<p><strong>Poetry</strong> set to Centered centres every line on the page and adds space between them.</p><p><strong>Signature</strong> set to Cursive Paragraph turns the paragraph you're in into a handwritten signature.</p>"
               + shot("hero-poem", "A centred poem with a cursive signature")),
         "Type / in Spillbook to insert quotes and rules, highlight text and style the page.")

    scenes = ["Show attraction through one colour and one involuntary gesture. Never name the feeling.",
              "Let a familiar room feel strange through a single sound. Leave its source unseen.",
              "Write a farewell using only practical advice. Let one detail betray the speaker.",
              "Give a character a secret that changes how they handle an ordinary object.",
              "Make two people disagree about the weather while they discuss something else.",
              "Describe a moment of relief without using the words calm, safe or happy."]
    sample = "The kettle was on. The kettle was always on, because Mum believed a warm kettle kept the house from sulking. I moved the kettle. The house sulked."
    page("writing-tools.html", "Writing tools", "The Writing Room holds five small tools. They work on your page, on your Mac, with no account and no internet.", ["?", "!", "…"],
         sec("Open the Writing Room", "<p>Type <kbd>/</kbd> at the start of a line, then choose <strong>Writing Room</strong>.</p>")
         + sec("Scene Roulette", f'<p>Gives you something to write about. Six prompts are built in, and these are all of them.</p><div class="model"><p class="out" id="scene" aria-live="polite" style="margin:0 0 1rem;min-height:3.3em">{scenes[4]}</p><button class="btn plain small" id="shuffle" type="button">Shuffle</button></div><script type="application/json" id="scenes">{json.dumps(scenes)}</script>')
         + sec("Echoes and Rhythm", f'''<p><strong>Echoes</strong> lists the words you repeat, most used first, up to 20. It skips short and common words such as "the" and "and".</p>
<p><strong>Rhythm</strong> shows the length of your last eight sentences as bars, with the word count beside each. If the bars are all the same length, so are your sentences.</p>
<p>Change this text and watch both.</p>
<div class="model"><label class="vh" for="draft">Text to check</label><textarea id="draft" spellcheck="false">{sample}</textarea><h3 style="margin-top:1rem">Echoes</h3><p class="out" id="echo" style="margin-top:.3rem"></p><h3 style="margin-top:1rem">Rhythm</h3><ul class="bars" id="bars"></ul></div>''')
         + sec("Time Capsule", '<p>Types the date and time at your cursor, for example "22 Dec 2026, 4:25 pm". The format follows your Mac\'s language and region.</p>')
         + sec("Read Aloud", "<p>Reads the whole page in your Mac's speech voice. Choose <strong>Read Aloud / Stop</strong> again to stop. Switching or adding a page stops it too.</p>"),
         "Try the Writing Room: scene prompts, repeated words, sentence rhythm, time stamps and Read Aloud.")

    gallery = '<section class="theme" id="how-themes-work" style="--bg:#fff;--fg:#17264A;--ff:var(--type)"><div><h2>How themes work</h2></div><div><p style="font-family:var(--read)">A theme sets the page colour, the text colour and the font. Choose one from the <strong>Themes</strong> menu or press its shortcut. Spillbook remembers it.</p><p style="font-family:var(--read);margin:0">To change the font or add paper texture on one page only, use the <a href="slash-menu.html" style="font-family:inherit">slash menu</a>.</p></div></section>\n'
    for i, (n, bg, fg, ff, font, d) in enumerate(THEMES, 1):
        gallery += (f'<article class="theme" id="{slug(n)}" style="--bg:{bg};--fg:{fg};--ff:{html.escape(ff)}"><div><h2>{n}</h2><p>{d} The font is {font}.</p><p>{keys(f"⌘ {i}")}</p>'
                    f'<a href="index.html?theme={i}">Type on this theme</a></div><img src="assets/img/theme-{slug(n)}.webp" width="1800" height="1059" loading="lazy" alt="A journal page in the {n} theme"></article>\n')
    page("themes.html", "Themes", "Eight ways for a page to look. Each has its own colours and its own font.", ["1", "2", "8"], gallery,
         "All eight Spillbook themes in their own colours and fonts, from Green Terminal to Midnight Press.")

    boards = "".join(f'<li data-pack="{n}"><div><h3>{n}</h3>{f'<p>{d}</p>' if d else ''}</div><div class="row"><button class="key go" type="button" aria-label="Play {n}">Play</button>'
                     + "".join(f'<button class="key{" sp" if k == " " else ""}" type="button" data-k="{k}" aria-label="{a}, {n}">{t}</button>' for k, t, a in
                               [("a", "a", "A key"), ("s", "s", "S key"), ("d", "d", "D key"), (" ", "space", "Space"), ("Enter", "↵", "Return"), ("Backspace", "⌫", "Backspace")])
                     + "</div></li>" for n, d in PACKS)
    page("sounds.html", "Sounds", "Fifteen keyboards. Press the keys to hear them before you choose.", ["♪", "k", "⌫"],
         sec("Play the keyboards", f'<p style="max-width:none"><button class="btn plain small" id="hush" type="button" aria-pressed="false">Sound is on</button> These are the app\'s own sounds. Press a key, or press Play for a quick line. Fast playing is softer here too.</p><ul class="boards">{boards}</ul>', True)
         + sec("Choose one", "<p>Open the <strong>Sound</strong> menu and pick a keyboard. The checkmark shows the current one. <strong>Preview Sound</strong> plays it.</p><p>Letting go of a key makes a sound as well. Most keyboards have their own recordings for Space and Return.</p>")
         + sec("Natural or Original", '<p>This setting is in the <a href="slash-menu.html">slash menu</a>, under <strong>Typing Feel</strong>.</p>' + table(["Feel", "What you hear"], [
             ["Natural, the default", "Fast typing gets quieter, so a burst of keys doesn't shout. Each key varies a little in volume and pitch. A held key sounds once."],
             ["Original", "Every key plays its recording as it is."]]))
         + sec("Volume", "<p>The bottom of the Sound menu has 0%, 25%, 50%, 75% and 100%. It starts at 50%. Choose 0% to silence the keyboard. Keys only sound while the Spillbook window is active.</p>")
         + sec("Backspace", table(["Setting", "Choices"], [["Distinct Backspace", "On or off. It starts on, so deleting sounds different from typing."], ["Backspace Sound", "Follow Keyboard, or any of the fifteen keyboards"], ["Backspace Volume", "100%, 75%, 50%, 25%, 0%"]]))
         + sec("Mouse", table(["Setting", "Choices"], [["Mouse Clicks", "On or off"], ["Mouse Tone", "Classic, Soft, Deep"], ["Mouse Volume", "100%, 75%, 50%, 25%, 0%"]]))
         + sec("Sound credits", f'<p>Most of the recordings are by Thomas Lai, from his kbsim project (MIT licence). Cherry KC 1000 and the mouse click are in the public domain (CC0). Terminal is by Hog Bay Software (MIT licence). The <a href="{REPO}/blob/main/THIRD-PARTY-NOTICES.md">notices file</a> lists every source.</p>'),
         "Play all fifteen Spillbook keyboards in your browser, then set volume, Backspace and mouse sounds.")

    use = {"1": "Green", "2": "Amber", "3": "Moonlight", "4": "Ivory", "5": "Ribbon", "6": "Carbon", "7": "Rose", "8": "Midnight",
           "-": "Smaller text", "=": "Larger text", "Q": "Quit", "W": "Close", "T": "Centre line", "O": "Import", "A": "Select all",
           "S": "Save", "Z": "Undo", "X": "Cut", "C": "Copy", "V": "Paste", "N": "New page", "/": "Slash menu"}
    rows = [["`"] + list("1234567890-=") + ["⌫*1.6"], ["⇥*1.5"] + list("QWERTYUIOP[]\\"), ["⇪*1.8"] + list("ASDFGHJKL;'") + ["↵*1.8"],
            ["⇧*2.3"] + list("ZXCVBNM,./") + ["⇧*2.3"]]
    board = ""
    for r in rows:
        board += "<div>"
        for k in r:
            k, _, w = k.partition("*")
            board += f'<span{" class=use" if k in use else ""}{f" style=--w:{w}" if w else ""}>{k}' + (f"<small>{use[k]}</small>" if k in use else "") + "</span>"
        board += "</div>"
    board += '<div><span>⌃</span><span>⌥</span><span class="mod" style="--w:1.5">⌘<small>Hold this</small></span><span style="--w:6"></span><span class="mod" style="--w:1.5">⌘<small>Hold this</small></span><span>⌥</span></div>'

    def sheet(title, rows_):
        return f'<div><h2>{title}</h2>' + table(["Action", "Keys"], [[a, keys(k) if k else "Menu only"] for a, k in rows_]) + "</div>"
    page("shortcuts.html", "Keyboard shortcuts", "Every shortcut in Spillbook, on one sheet.", ["⌘", "⇧", "/"],
         sec("Hold Command and press", f'<div class="board" role="img" aria-label="A keyboard with every Command shortcut labelled. The tables below list the same shortcuts.">{board}</div><p class="noprint"><button class="btn plain small" id="print" type="button">Print this sheet</button></p>', True)
         + '<section class="sec wide" id="every-shortcut"><h2>Every shortcut</h2><div class="lists">'
         + sheet("Journal menu", [("New Page", "⌘ N"), ("Import Page…", "⌘ O"), ("Save", "⌘ S"), ("Export Page…", "⇧ ⌘ S"), ("Close", "⌘ W")])
         + sheet("Edit menu", [("Undo", "⌘ Z"), ("Redo", "⇧ ⌘ Z"), ("Cut", "⌘ X"), ("Copy", "⌘ C"), ("Paste", "⌘ V"), ("Select All", "⌘ A")])
         + sheet("View menu", [("Full Screen", "⌃ ⌘ F"), ("Typewriter Scrolling", "⌘ T"), ("Larger Text", "⌘ ="), ("Smaller Text", "⌘ -"), ("Vintage Initial", ""), ("Auto-capitalize First Letter", "")])
         + sheet("Themes menu", [(t[0], f"⌘ {i}") for i, t in enumerate(THEMES, 1)])
         + sheet("Writing", [("Slash menu, at the start of a line", "/"), ("Slash menu, anywhere", "⌘ /"), ("Quit Spillbook", "⌘ Q")])
         + '<div><h2>Good to know</h2><p>Text size moves 2 points at a time, from 12 to 48. It starts at 21.</p><p>The Sound menu has no shortcuts.</p></div></div></section>',
         "Every Spillbook keyboard shortcut on one printable sheet.")

    page("privacy-and-files.html", "Privacy and files", "Your writing stays on your Mac, in plain files that any text editor can open. The app never connects to the internet.", ["~", "/", "."],
         sec("What gets sent", f'<p>Nothing. Spillbook has no account, no analytics and no update check, and its <a href="{REPO}">source code</a> makes no network requests.</p><p>Your Mac handles spelling and the Read Aloud voice, as it does for other apps.</p>')
         + sec("Where your writing is", '''<div class="mac"><b>Your Mac</b><div><div><b>Page files</b><p>Your words, one Markdown file for each page</p></div><div><b>Settings</b><p>Theme, text size and sound</p><p>Highlights and large first letters</p><p>Each page's font, ornament, texture, poetry and signature</p></div></div></div>
<div class="path"><span>Pages</span>~/Library/Application Support/Spillbook/Drafts/<span>Page titles</span>~/Library/Application Support/Spillbook/Page titles.json</div>
<p>To see the folder, open Finder, choose <strong>Go</strong>, then <strong>Go to Folder…</strong>, and paste the first path. Each file has a random name ending in <code>.md</code>. Titles are kept separately, so a page file holds only your body text.</p>
<p>If you copy a page file, you copy the words. Highlights and styles stay behind in the settings.</p>''')
         + sec("When it saves", "<p>After every change, when you switch pages, when you close the window and when you quit. If a save fails, Spillbook shows the error and won't quit until the page is saved.</p>")
         + sec("Take your writing out", "<p>Choose <strong>Export Page…</strong> in the Journal menu, or press " + keys("⇧ ⌘ S") + ", to save a page as a <code>.md</code> file named after its title.</p><p><strong>Import Page…</strong>, " + keys("⌘ O") + ", brings a plain text file in as a new page.</p>")
         + sec("This website", "<p>This site has no tracking and no cookies, and loads nothing from other sites. What you type on the live page stays in your browser and is gone when you close the tab.</p>"),
         "Where Spillbook keeps your pages, when it saves, and why nothing is sent anywhere.")

    page("faq.html", "Questions", "Short answers. If yours is missing, the last one tells you where to ask.", ["?", "?", "!"],
         sec("Why does macOS block it?", WHY + '<p><a href="getting-started.html#download-and-open">Here are the steps.</a></p>')
         + sec("Where are my pages?", '<p>In a folder in your Library. <a href="privacy-and-files.html#where-your-writing-is">Privacy and files</a> has the path.</p>')
         + sec("How do I delete a page?", "<p>There's no delete command yet. Quit Spillbook, open the Drafts folder and move the file to the Bin.</p>")
         + sec("How do I turn the sound off?", "<p>Open the <strong>Sound</strong> menu and choose 0%. To silence only the mouse, turn off <strong>Mouse Clicks</strong>.</p>")
         + sec("Can I have red spelling lines?", "<p>No. Spillbook corrects spelling as you type and shows no underlines. Press " + keys("⌘ Z") + " to undo a correction.</p>")
         + sec("Why did my highlights vanish?", "<p>You're probably looking at a copy of the file. Highlights are kept in Spillbook's settings, and the Markdown file holds only the words.</p>")
         + sec("Why is the first letter so big?", '<p>That paragraph has a <a href="pages-and-titles.html#large-first-letters">vintage initial</a>. Choose <strong>Remove Vintage Initial</strong> in the slash menu.</p>')
         + sec("Does it sync between Macs?", "<p>No. Pages stay on the Mac where you wrote them. Use <strong>Export Page…</strong> to move one.</p>")
         + sec("Can I import a Word file?", "<p>No. <strong>Import Page…</strong> reads plain text, such as <code>.txt</code> and <code>.md</code> files, and shows an error for anything else.</p>")
         + sec("Is it on Windows or iPhone?", "<p>No. Spillbook is a Mac app.</p>")
         + sec("Where do I report a problem?", f'<p>On <a href="{REPO}/issues">GitHub</a>. Say what you did, what happened, and which macOS version you have.</p>'),
         "Answers about the first-open warning, deleting pages, sound, spelling, syncing and importing.")


if __name__ == "__main__":
    front()
    docs()
    print("Wrote", len(ORDER) + 1, "pages")
