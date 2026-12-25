"""Copies Sources/ for the recorder, with showing the window and playing sound switched off."""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# What to replace in which file. A line that is no longer there stops the build.
CHANGES = {
    "Editor.swift": [
        ("        let cursor = firstRect(forCharacterRange: selectedRange(), actualRange: nil)\n", ""),
        ("menu.popUp(positioning: nil, at: cursor.origin, in: nil)", "captureMenu(menu)")
    ],
    "Workspace.swift": [("let window = NSWindow(", "let window = QuietWindow(")],
    "Lifecycle.swift": [
        ("        window.center()\n        window.makeKeyAndOrderFront(nil)\n", ""),
        ("        app.activate(ignoringOtherApps: true)\n", ""),
    ],
    "WritingRoom.swift": [("alert.beginSheetModal(for: window) {", "captureAlert(alert) {")],
    "ColourMeanings.swift": [("alert.beginSheetModal(for: window) {", "captureAlert(alert) {")],
    "KeySounds.swift": [
        (
            "return player.play()",
            "logSound(player, folder: sound.folder, key: sound.key, phase: sound.phase)\n        return true",
        )
    ],
    "SoundLibrary.swift": [("player.prepareToPlay()", "")],
}


def main(out):
    out.mkdir(parents=True, exist_ok=True)
    for source in (ROOT / "Sources").glob("*.swift"):
        text = source.read_text()
        for old, new in CHANGES.get(source.name, []):
            if old not in text:
                sys.exit(f"{source.name} changed: cannot find {old!r}")
            text = text.replace(old, new)
        if source.name != "main.swift":
            (out / source.name).write_text(text)
    # The recorder takes the place of the app's own main.swift.
    (out / "main.swift").write_text((Path(__file__).parent / "recorder.swift").read_text())


if __name__ == "__main__":
    main(Path(sys.argv[1]))
