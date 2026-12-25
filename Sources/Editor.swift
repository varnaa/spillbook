import Cocoa

class Editor: NSTextView {
    var paperTexture = "None" {
        didSet {
            if paperTexture != oldValue {
                paperTile = nil
                needsDisplay = true
            }
        }
    }
    private var paperTile: NSColor?

    private func texturePattern() -> NSColor {
        if let paperTile { return paperTile }
        let image = NSImage(size: NSSize(width: 128, height: 128))
        image.lockFocus()
        var seed = 47
        func randomUnit() -> CGFloat {
            seed = (seed * 48271) % 2_147_483_647
            return CGFloat(seed % 1000) / 1000
        }
        let strength: CGFloat = paperTexture == "Linen" ? 0.032 : (paperTexture == "Faded Stationery" ? 0.035 : 0.065)
        NSColor.brown.withAlphaComponent(strength).setFill()
        if paperTexture == "Linen" {
            for n in stride(from: 0, to: 128, by: 4) {
                NSRect(x: n, y: 0, width: 1, height: 128).fill()
                NSRect(x: 0, y: n, width: 128, height: 1).fill()
            }
        } else {
            let count = paperTexture == "Parchment" ? 650 : paperTexture == "Aged Ivory" ? 350 : 180
            for _ in 0..<count {
                let x = randomUnit() * 125
                let y = randomUnit() * 125
                let width: CGFloat = paperTexture == "Parchment" ? 2 + randomUnit() * 3 : 1
                NSRect(x: x, y: y, width: width, height: 1).fill()
            }
        }
        image.unlockFocus()
        let pattern = NSColor(patternImage: image)
        paperTile = pattern
        return pattern
    }

    override func drawBackground(in rect: NSRect) {
        super.drawBackground(in: rect)
        guard paperTexture != "None" else { return }
        texturePattern().setFill()
        rect.fill()
    }

    // Resolve a click at the leading edge before AppKit can scroll the document.
    func lineStart(at point: NSPoint) -> Int? {
        guard let layout = layoutManager, let container = textContainer, !string.isEmpty else { return nil }
        layout.ensureLayout(for: container)
        let local = NSPoint(x: point.x - textContainerOrigin.x, y: point.y - textContainerOrigin.y)
        let glyph = layout.glyphIndex(for: local, in: container)
        guard glyph < layout.numberOfGlyphs else { return nil }
        var line = NSRange()
        let used = layout.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: &line)
        guard local.y >= used.minY, local.y < used.maxY, local.x <= used.minX + 2 else { return nil }
        let start = layout.characterIndexForGlyph(at: line.location)
        guard
            (string as NSString).substring(with: NSRange(location: start, length: 1)).rangeOfCharacter(from: .letters)
                != nil
        else { return nil }
        return start
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let start =
            event.clickCount == 1 && event.modifierFlags.intersection([.shift, .command, .option]).isEmpty
            ? lineStart(at: point) : nil
        super.mouseDown(with: event)
        if let start, selectedRange().length == 0, start <= string.utf16.count {
            setSelectedRange(NSRange(location: start, length: 0), affinity: .downstream, stillSelecting: false)
        }
    }
    var insertBlock: ((String) -> Void)?
    var initialEnabled: (() -> Bool)?
    var toggleInitial: (() -> Void)?
    var appendStyleMenus: ((NSMenu) -> Void)?

    override func keyDown(with event: NSEvent) {
        let pos = selectedRange().location
        let content = string as NSString
        if prefs.bool(forKey: "autoCapitalize"), selectedRange().length == 0, pos == content.length,
            event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
            let chars = event.characters, chars.count == 1,
            chars.unicodeScalars.allSatisfy({ CharacterSet.lowercaseLetters.contains($0) }),
            string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        {
            insertText(chars.uppercased(), replacementRange: selectedRange())
            return
        }
        if event.characters == "/", event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
            pos <= content.length, pos == 0 || content.substring(with: NSRange(location: pos - 1, length: 1)) == "\n"
        {
            showSlashMenu()
            return
        }
        super.keyDown(with: event)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "/" {
            showSlashMenu()
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    func showSlashMenu() {
        let menu = NSMenu()
        for (title, block) in [
            ("Typewriter Pull Quote", "❝  Quote  ❞\n"), ("Vintage Rule", "────────────────────\n"),
            ("Ornamental Rule", "────── ✦ ──────\n"), ("Floral Rule", "❧ ─────────── ❧\n"),
            ("Double Rule", "════════════════════\n"), ("Literal Slash", "/"),
        ] {
            let item = menu.addItem(withTitle: title, action: #selector(insertMenuBlock(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = block
        }
        let initial = menu.addItem(
            withTitle: initialEnabled?() == true ? "Remove Vintage Initial" : "Add Vintage Initial",
            action: #selector(toggleMenuInitial(_:)), keyEquivalent: "")
        initial.target = self
        appendStyleMenus?(menu)
        let rect = firstRect(forCharacterRange: selectedRange(), actualRange: nil)
        menu.popUp(positioning: nil, at: NSPoint(x: rect.minX, y: rect.minY), in: nil)
    }

    @objc func toggleMenuInitial(_ item: NSMenuItem) { toggleInitial?() }

    @objc func insertMenuBlock(_ item: NSMenuItem) {
        if let block = item.representedObject as? String { insertBlock?(block) }
    }

    func centerLine() {
        guard prefs.bool(forKey: "center"), let layout = layoutManager, let container = textContainer,
            let scroll = enclosingScrollView
        else { return }
        layout.ensureLayout(for: container)
        let i = selectedRange().location
        let rect =
            string.isEmpty
            ? NSRect(x: 0, y: 0, width: 1, height: 30)
            : i == (string as NSString).length && !layout.extraLineFragmentRect.isEmpty
                ? layout.extraLineFragmentRect
                : layout.lineFragmentRect(
                    forGlyphAt: layout.glyphIndexForCharacter(at: max(0, min(i, (string as NSString).length - 1))),
                    effectiveRange: nil)
        // Keep the chapter heading centered until the opening line wraps.
        let offset = rect.minY < 1 ? 0 : max(0, textContainerOrigin.y + rect.midY - scroll.contentSize.height / 2)
        scroll.contentView.scroll(to: NSPoint(x: 0, y: offset))
        scroll.reflectScrolledClipView(scroll.contentView)
    }
}
