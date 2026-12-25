"""Writes shots.json, the steps for the still pictures. Run from build/film."""
from recording import Recording
from words import CHOOSE, INKS, PLACE, STORY, THEMES, WAY

SAMPLE_PAGE = "\n".join([WAY, PLACE, STORY, "", CHOOSE])


def write_page(app, theme, size, text):
    app.do("theme", s=theme)
    app.do("size", v=size)
    app.new_page()
    app.do("text", s=text)


def themes(app):
    app.window(1000, 560)
    app.do("center", on=False)
    for theme in THEMES:
        write_page(app, theme, 30, SAMPLE_PAGE)
        app.do("end")
        app.do("snap", s=f"theme-{theme.lower().replace(' ', '-')}.png")


def unfinished_line(app):
    write_page(app, "Green Terminal", 36, WAY + "\n" + PLACE + "\nto tell my sto")
    app.do("snap", s="hero-terminal.png")


def chapter_opening(app):
    write_page(app, "Midnight Press", 30, CHOOSE + "\n\n" + WAY)
    app.do("caret", s="This is")
    app.do("style", k="chapter", s="Victorian")
    app.do("initial")
    app.do("style", k="illumination", s="Gold")
    app.do("end")
    app.do("snap", s="hero-midnight.png")


def highlighted_lines(app):
    write_page(app, "Ivory Paper", 29, SAMPLE_PAGE)
    for line, ink in ((WAY, "Honey"), (PLACE, "Rose"), ("to tell my story", "Sage"), (CHOOSE, "Lagoon")):
        app.do("select", s=line)
        app.do("mark", v=INKS[ink])
    app.do("end")
    app.do("header", on=False)
    app.do("snap", s="hero-highlights.png")


def signed_poem(app):
    write_page(app, "Rose Letter", 30, "\n".join([WAY, PLACE, CHOOSE, "", "Varnaa"]))
    app.do("caret", s="Varnaa")
    app.do("style", k="signature", s="Cursive Paragraph")
    app.do("style", k="poetry", s="Centered")
    app.do("style", k="divider", s="Fleuron")
    app.do("end")
    app.do("snap", s="hero-poem.png")


def long_page(app):
    app.window(1080, 664)
    write_page(app, "Moonlight", 21, "\n\n".join([WAY, PLACE, STORY, CHOOSE]))
    app.do("end")
    app.do("scrolltop", v=0.0)
    app.do("snap", s="hero-long.png")


def main():
    app = Recording()
    app.do("scale", v=2.0)
    themes(app)
    app.window(1080, 640)
    unfinished_line(app)
    chapter_opening(app)
    highlighted_lines(app)
    signed_poem(app)
    long_page(app)
    app.save("shots.json")


if __name__ == "__main__":
    main()
