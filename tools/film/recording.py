"""The list of steps the recorder carries out in the real app. recorder.swift reads it as JSON."""
import json


class Recording:
    def __init__(self):
        self.steps = []
        self.shots = {}  # for clips.py: the pictures taken for each clip, and how long each stays

    def do(self, action, **settings):
        self.steps.append({"op": action, **settings})

    def new_page(self, title="Untitled"):
        self.do("new", s=title)
        self.do("focus", s="body")

    def window(self, width, height):
        self.do("win", w=float(width), h=float(height))

    def pick(self, choice, submenu=None):
        """Chooses from the slash menu. A choice on the first level has no submenu."""
        self.do("pick", s=choice, **({"in": submenu} if submenu else {}))

    def save(self, path):
        with open(path, "w") as file:
            json.dump(self.steps, file)
