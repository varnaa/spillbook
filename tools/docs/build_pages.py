"""Writes the eleven help pages into docs/. Run: python3 tools/docs/build_pages.py

docs/index.html is written by hand. The published files in docs/ are plain HTML and need no build step to serve.
"""
import hashlib
import re

import help_pages
from page_shell import DOCS


def versioned_link(match):
    file = match[1]
    version = hashlib.sha256((DOCS / file).read_bytes()).hexdigest()[:8]
    return f'"{file}?v={version}"'


def stamp_versions():
    """Browsers keep scripts and styles for hours. A version in each link makes a new page load its own files."""
    for page in DOCS.glob("*.html"):
        page.write_text(re.sub(r'"(assets/\w+\.(?:css|js))(?:\?v=\w+)?"', versioned_link, page.read_text()))


if __name__ == "__main__":
    help_pages.write_all()
    stamp_versions()
    print("Wrote the help pages")
