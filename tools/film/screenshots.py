"""The pages shown in the still pictures."""
import json
from words import WAY, PLACE, STORY, CHOOSE

PAGE = "\n".join([WAY, PLACE, STORY, "", CHOOSE])
O = []


def op(o, **k):
    O.append(dict(op=o, **k))


def page(theme, size, text, title="Untitled"):
    op("theme", s=theme); op("size", v=size); op("new", s=title); op("focus", s="body"); op("text", s=text)


op("scale", v=2.0); op("win", w=1000., h=560.); op("center", on=False)
for theme in ("Green Terminal", "Amber Terminal", "Moonlight", "Ivory Paper", "Vintage Ribbon", "Blue Carbon", "Rose Letter", "Midnight Press"):
    page(theme, 30, PAGE); op("end"); op("snap", s="theme-%s.png" % theme.lower().replace(" ", "-"))
op("win", w=1080., h=640.)
page("Green Terminal", 36, WAY + "\n" + PLACE + "\nto tell my sto"); op("snap", s="hero-terminal.png")
page("Midnight Press", 30, CHOOSE + "\n\n" + WAY); op("caret", s="This is"); op("style", k="chapter", s="Victorian")
op("initial"); op("style", k="illumination", s="Gold"); op("end"); op("snap", s="hero-midnight.png")
page("Ivory Paper", 29, PAGE)
for line, ink in ((WAY, 0xFFCA46), (PLACE, 0xF38FBA), ("to tell my story", 0x83C798), (CHOOSE, 0x56C8DB)):
    op("select", s=line); op("mark", v=ink)
op("end"); op("header", on=False); op("snap", s="hero-highlights.png")
page("Rose Letter", 30, "\n".join([WAY, PLACE, CHOOSE, "", "Varnaa"]))
op("caret", s="Varnaa"); op("style", k="signature", s="Cursive Paragraph"); op("style", k="poetry", s="Centered")
op("style", k="divider", s="Fleuron"); op("end"); op("snap", s="hero-poem.png")
op("win", w=1080., h=664.)
page("Moonlight", 21, "\n\n".join([WAY, PLACE, STORY, CHOOSE])); op("end"); op("scrolltop", v=0.); op("snap", s="hero-long.png")
json.dump(O, open("shots.json", "w"))
