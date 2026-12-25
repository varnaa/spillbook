"""The ten help pages. The words are in copy.json, so this file holds only the layout and the app's own names."""
import html, json

import slash_items
from build_pages import DOCS, FOOT, REPO, DMG, THEMES, PACKS, film, open_steps, page, slug, steps, table
from copy_text import T, keys, plain

SCENES = [  # the app's own prompts, from Sources/WritingRoom.swift
    "Show attraction through one colour and one involuntary gesture. Never name the feeling.",
    "Let a familiar room feel strange through a single sound. Leave its source unseen.",
    "Write a farewell using only practical advice. Let one detail betray the speaker.",
    "Give a character a secret that changes how they handle an ordinary object.",
    "Make two people disagree about the weather while they discuss something else.",
    "Describe a moment of relief without using the words calm, safe or happy."]


def sec(anchor, title, *body, wide=False):
    return f'<section class="sec{" wide" if wide else ""}" id="{anchor}"><h2>{T(title)}</h2><div>{"".join(body)}</div></section>\n'


def named(name, *body):
    """A section whose heading is the app's own name for the thing."""
    return f'<section class="sec" id="{slug(name)}"><h2>{name}</h2><div>{"".join(body)}</div></section>\n'


def p(*names):
    return "".join(f"<p>{T(n)}</p>" for n in names)


def shot(picture, name, height=1113):
    return (f'<figure><img src="assets/img/{picture}.webp" width="1800" height="{height}" loading="lazy" alt="">'
            f"<figcaption>{T(name)}</figcaption></figure>")


def several(prefix, *numbers):
    return [T(f"{prefix}.{n}") for n in numbers]


def bullets(items):
    return "<ul>" + "".join(f"<li>{i}</li>" for i in items) + "</ul>"


def heads(*names):
    return [T("col." + n) for n in names]


def write(file, key, caps, *body):
    page(file, plain(key + ".title"), T(key + ".lede"), caps, "".join(body), plain(key + ".desc"))


def slash_page():
    count = slash_items.check()

    def tiles(app, choices, lines=False):
        out = ""
        for c in choices:
            line = f"<p>{T('slash.i.' + slug(c))}</p>" if lines else ""
            src = f"assets/img/slash/{slash_items.picture(app, c)}.webp"
            out += f'<li data-item="{html.escape(c)}"><img src="{src}" width="900" height="562" loading="lazy" alt=""><h3>{c}</h3>{line}</li>'
        return f'<ul class="picks">{out}</ul>'
    body = sec("open-it", "slash.open.h", p("slash.open.p", "slash.open.count"),
               '<figure><img src="assets/img/slash-menu.webp" width="1600" height="1077" alt="">'
               f'<figcaption>{T("slash.open.cap")}</figcaption></figure>')
    for name, app, choices in slash_items.GROUPS:
        if app is None:
            body += sec("insert-something", "slash.first.h", p("slash.first.p"), tiles(app, choices, True), p("slash.first.note"))
        else:
            body += named(app, p("slash." + slug(app)), tiles(app, choices))
    write("slash-menu.html", "slash", ["/", "❦", "❝"], body)
    file = DOCS / "slash-menu.html"
    file.write_text(file.read_text().replace("</head>", '<link rel="stylesheet" href="assets/slash.css">\n</head>', 1))
    shown = file.read_text().count("data-item=")
    if shown != count:
        raise SystemExit(f"slash-menu.html shows {shown} choices, the app has {count}")


def docs():
    write("welcome.html", "welcome", "hi!",
          sec("your-first-five-minutes", "welcome.first.h", steps(several("welcome.first", 1, 2, 3, 4))),
          film("walkthrough", T("welcome.film.h"), T("welcome.film.p"), "sec", "watch-the-tour"),
          sec("what-you-get", "welcome.get.h", bullets(several("welcome.get", *range(1, 8))), shot("hero-terminal", "welcome.get.cap")),
          sec("find-your-way", "welcome.find.h", bullets(f'<a href="{u}">{T(f"welcome.find.{i}")}</a>' for i, u in enumerate(
              ["pages-and-titles.html", "writing-tools.html", "shortcuts.html", "privacy-and-files.html", "faq.html"], 1))))

    write("getting-started.html", "start", ["↓", "⌘", "N"],
          sec("download-and-open", "start.dl.h", f'<p><a class="btn" href="{DMG}">{T("start.dl.button")}</a></p>', p("start.dl.needs"), open_steps(), p("open.why")),
          sec("write-your-first-page", "start.first.h", steps(several("start.first", 1, 2, 3, 4))),
          sec("make-it-yours", "start.yours.h", bullets(several("start.yours", 1, 2, 3)), p("start.yours.close")),
          sec("coming-from-clack", "start.clack.h", p("start.clack.p")),
          sec("build-it-from-source", "start.src.h", p("start.src.need"),
              f'<div class="path"><span>{T("start.src.get")}</span>git clone {REPO}.git<br>cd spillbook<span>{T("start.src.build")}</span>scripts/build.sh'
              f'<span>{T("start.src.test")}</span>scripts/test.sh</div>', p("start.src.done")))

    inks = [("Lagoon", "#56C8DB"), ("Rose", "#F38FBA"), ("Honey", "#FFCA46"), ("Sage", "#83C798"), ("Lavender", "#B49AEC")]
    listed = {app: choices for _, app, choices in slash_items.GROUPS}
    write("pages-and-titles.html", "pages", ["A", "b", "c"],
          sec("add-a-page", "pages.add.h", p("pages.add.p")),
          sec("name-a-page", "pages.name.h", p("pages.name.p", "pages.name.same")),
          sec("switch-pages", "pages.switch.h", p("pages.switch.p")),
          sec("hidden-controls", "pages.fade.h", p("pages.fade.p")),
          sec("typewriter-scrolling", "pages.type.h", p("pages.type.p"), shot("hero-long", "pages.type.cap", 1153)),
          sec("style-one-page", "pages.style.h", p("pages.style.p"),
              table(heads("setting", "choices"), [[n, ", ".join(listed[n])] for n in
                                                  ("Font", "Title Divider", "Chapter Ornament", "Paper Texture", "Poetry", "Signature")]),
              p("pages.style.both"), shot("hero-poem", "pages.style.cap")),
          sec("large-first-letters", "pages.init.h", f'<p class="initial">{T("pages.init.demo")}</p>', steps(several("pages.init", 1, 2, 3)), p("pages.init.note")),
          sec("highlights", "pages.hl.h", "<p>" + " ".join(f'<mark style="background:{c}">{n}</mark>' for n, c in inks) + "</p>", p("pages.hl.p", "pages.hl.keep"),
              '<figure><img src="assets/img/hero-highlights.webp" width="1800" height="1113" loading="lazy" alt=""></figure>'),
          sec("spelling-and-capitals", "pages.spell.h", p("pages.spell.p", "pages.spell.cap")))

    slash_page()

    write("writing-tools.html", "tools", ["?", "!", "…"],
          sec("open-the-writing-room", "tools.open.h", p("tools.open.p")),
          named("Scene Roulette", p("tools.scene.p"), f'<div class="model"><p class="out" id="scene" aria-live="polite" style="margin:0 0 1rem;min-height:3.3em">{SCENES[4]}</p>'
                f'<button class="btn plain small" id="shuffle" type="button">Shuffle</button></div><script type="application/json" id="scenes">{json.dumps(SCENES)}</script>'),
          sec("echoes-and-rhythm", "tools.er.h", p("tools.echo.p", "tools.rhythm.p", "tools.er.try"),
              f'<div class="model"><label class="vh" for="draft">{T("tools.er.try")}</label><textarea id="draft" spellcheck="false">{T("tools.er.sample")}</textarea>'
              '<h3 style="margin-top:1rem">Echoes</h3><p class="out" id="echo" style="margin-top:.3rem"></p><h3 style="margin-top:1rem">Rhythm</h3><ul class="bars" id="bars"></ul></div>'),
          named("Time Capsule", p("tools.time.p")),
          named("Read Aloud", p("tools.read.p")))

    gallery = ('<section class="theme" id="how-themes-work" style="--bg:#fff;--fg:#1C0846;--ff:var(--type)"><div><h2>' + T("themes.how.h") + '</h2></div>'
               f'<div style="--ff:var(--read)">{p("themes.how.p", "themes.how.one")}</div></section>\n')
    for i, (n, bg, fg, ff, font, *_) in enumerate(THEMES, 1):
        gallery += (f'<article class="theme" id="{slug(n)}" style="--bg:{bg};--fg:{fg};--ff:{html.escape(ff)}"><div><h2>{n}</h2><p>{T(f"themes.{i}")} {T("themes.font")} {font}.</p><p>{keys(f"⌘ {i}")}</p>'
                    f'</div><video data-clip src="assets/clips/theme-{slug(n)}.mp4" poster="assets/clips/theme-{slug(n)}.webp" width="1280" height="722" muted loop playsinline preload="none" aria-label="{n}"></video></article>\n')
    write("themes.html", "themes", ["1", "2", "8"], gallery)

    row = [("a", "a", "A"), ("s", "s", "S"), ("d", "d", "D"), (" ", "space", "Space"), ("Enter", "↵", "Return"), ("Backspace", "⌫", "Backspace")]
    boards = ""
    for n, *_ in PACKS:
        about = f"<p>{T('sounds.p.' + slug(n))}</p>" if slug(n) in ("office-keyboard", "typewriter", "terminal", "laptop-keys", "cherry-kc-1000") else ""
        boards += (f'<li data-pack="{n}"><div><h3>{n}</h3>{about}</div><div class="row"><button class="key go" type="button" aria-label="Play {n}">Play</button>'
                   + "".join(f'<button class="key{" sp" if k == " " else ""}" type="button" data-k="{k}" aria-label="{a}, {n}">{t}</button>' for k, t, a in row) + "</div></li>")
    levels = "100%, 75%, 50%, 25%, 0%"
    on, off = html.escape(plain("sounds.on")), html.escape(plain("sounds.off"))
    write("sounds.html", "sounds", ["♪", "k", "⌫"],
          sec("play-the-keyboards", "sounds.play.h", f'<p style="max-width:none"><button class="btn plain small" id="hush" type="button" aria-pressed="false" data-on="{on}" data-off="{off}">{on}</button> {T("sounds.play.p")}</p><ul class="boards">{boards}</ul>', wide=True),
          sec("choose-one", "sounds.choose.h", p("sounds.choose.p", "sounds.choose.up")),
          sec("natural-or-original", "sounds.feel.h", p("sounds.feel.p"), table(heads("feel", "hear"), [["Natural", T("sounds.feel.nat")], ["Original", T("sounds.feel.orig")]])),
          sec("volume", "sounds.vol.h", p("sounds.vol.p")),
          sec("backspace", "sounds.back.h", table(heads("setting", "choices"), [["Distinct Backspace", T("sounds.back.on")], ["Backspace Sound", T("sounds.back.any")], ["Backspace Volume", levels]])),
          sec("mouse", "sounds.mouse.h", table(heads("setting", "choices"), [["Mouse Clicks", T("sounds.mouse.on")], ["Mouse Tone", "Classic, Soft, Deep"], ["Mouse Volume", levels]])),
          sec("sound-credits", "sounds.credit.h", p("sounds.credit.p")))
    shortcuts()

    write("privacy-and-files.html", "privacy", ["~", "/", "."],
          sec("what-gets-sent", "privacy.sent.h", p("privacy.sent.p", "privacy.sent.mac")),
          sec("where-your-writing-is", "privacy.where.h",
              f'<div class="mac"><b>{T("privacy.mac")}</b><div><div><b>{T("privacy.files")}</b>{p("privacy.files.p")}</div><div><b>{T("privacy.set")}</b>{p("privacy.set.1", "privacy.set.2", "privacy.set.3")}</div></div></div>'
              f'<div class="path"><span>{T("privacy.path1")}</span>~/Library/Application Support/Spillbook/Drafts/<span>{T("privacy.path2")}</span>~/Library/Application Support/Spillbook/Page titles.json</div>',
              p("privacy.where.p", "privacy.where.copy")),
          sec("when-it-saves", "privacy.save.h", p("privacy.save.p")),
          sec("take-your-writing-out", "privacy.out.h", p("privacy.out.p", "privacy.in.p")),
          sec("this-website", "privacy.site.h", p("privacy.site.p")))

    first = p("open.why") + f'<p><a href="getting-started.html#download-and-open">{T("faq.1.link")}</a></p>'
    write("faq.html", "faq", ["?", "?", "!"],
          *(sec(f"question-{i}", f"faq.{i}.q", first if i == 1 else p(f"faq.{i}.a")) for i in range(1, 12)))


def shortcuts():
    use = {"1": "Green", "2": "Amber", "3": "Moonlight", "4": "Ivory", "5": "Ribbon", "6": "Carbon", "7": "Rose", "8": "Midnight",
           "-": "Smaller", "=": "Larger", "Q": "Quit", "W": "Close", "T": "Scrolling", "O": "Import", "A": "Select All",
           "S": "Save", "Z": "Undo", "X": "Cut", "C": "Copy", "V": "Paste", "N": "New Page", "/": "Menu"}
    rows = [["`"] + list("1234567890-=") + ["⌫*1.6"], ["⇥*1.5"] + list("QWERTYUIOP[]\\"), ["⇪*1.8"] + list("ASDFGHJKL;'") + ["↵*1.8"],
            ["⇧*2.3"] + list("ZXCVBNM,./") + ["⇧*2.3"]]
    board = ""
    for r in rows:
        board += "<div>"
        for k in r:
            k, _, w = k.partition("*")
            board += f'<span{" class=use" if k in use else ""}{f" style=--w:{w}" if w else ""}>{k}' + (f"<small{' style=font-size:.58rem' if len(use[k]) > 7 else ''}>{use[k]}</small>" if k in use else "") + "</span>"
        board += "</div>"
    hold = f'<span class="mod" style="--w:1.5">⌘<small>{T("keys.hold")}</small></span>'
    board += f'<div><span>⌃</span><span>⌥</span>{hold}<span style="--w:6"></span>{hold}<span>⌥</span></div>'

    def sheet(title, items):
        return f"<div><h2>{title}</h2>" + table(heads("action", "keys"), [[a, keys(k) if k else T("keys.none")] for a, k in items]) + "</div>"
    write("shortcuts.html", "keys", ["⌘", "⇧", "/"],
          sec("hold-command-and-press", "keys.board.h", f'<div class="board" role="img" aria-label="{html.escape(plain("keys.board.h"))}">{board}</div>'
              f'<p class="noprint"><button class="btn plain small" id="print" type="button">{T("keys.print")}</button></p>', wide=True),
          f'<section class="sec wide" id="every-shortcut"><h2>{T("keys.all.h")}</h2><div class="lists">',
          sheet("Journal", [("New Page", "⌘ N"), ("Import Page…", "⌘ O"), ("Save", "⌘ S"), ("Export Page…", "⇧ ⌘ S"), ("Close", "⌘ W")]),
          sheet("Edit", [("Undo", "⌘ Z"), ("Redo", "⇧ ⌘ Z"), ("Cut", "⌘ X"), ("Copy", "⌘ C"), ("Paste", "⌘ V"), ("Select All", "⌘ A")]),
          sheet("View", [("Full Screen", "⌃ ⌘ F"), ("Typewriter Scrolling", "⌘ T"), ("Larger Text", "⌘ ="), ("Smaller Text", "⌘ -"), ("Vintage Initial", ""), ("Auto-capitalize First Letter", "")]),
          sheet("Themes", [(t[0], f"⌘ {i}") for i, t in enumerate(THEMES, 1)]),
          sheet(T("keys.writing.h"), [(T("keys.slash1"), "/"), (T("keys.slash2"), "⌘ /"), ("Quit Spillbook", "⌘ Q")]),
          f'<div><h2>{T("keys.good.h")}</h2>{p("keys.good.size", "keys.good.sound")}</div></div></section>')
