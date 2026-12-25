"""Copies Sources/ for the recorder, with showing the window and playing sound switched off."""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(sys.argv[1])
CHANGES = {
    "Editor.swift": [
        ("menu.popUp(positioning: nil, at: NSPoint(x: rect.minX, y: rect.minY), in: nil)", "captureMenu(menu, rect)")
    ],
    "Workspace.swift": [("let window = NSWindow(", "let window = QuietWindow(")],
    "Lifecycle.swift": [
        ("        window.center()\n        window.makeKeyAndOrderFront(nil)\n", ""),
        ("        app.activate(ignoringOtherApps: true)\n", ""),
    ],
    "WritingRoom.swift": [("alert.beginSheetModal(for: window) {", "captureAlert(alert) {")],
    "KeySounds.swift": [
        ("return player.play()", "logSound(event, folder, player, key, phase)\n        return true"),
        ("player.prepareToPlay()", ""),
        ("copy.prepareToPlay()", ""),
    ],
}
OUT.mkdir(parents=True, exist_ok=True)
for source in (ROOT / "Sources").glob("*.swift"):
    text = source.read_text()
    for old, new in CHANGES.get(source.name, []):
        if old not in text:
            sys.exit(f"{source.name} changed: cannot find {old!r}")
        text = text.replace(old, new)
    if source.name != "main.swift":
        (OUT / source.name).write_text(text)
(OUT / "main.swift").write_text((Path(__file__).parent / "recorder.swift").read_text())
