import Cocoa

final class Editor: NSTextView {
    var makeSlashMenu: (() -> NSMenu?)?

    var paperTexture = PaperTexture.none {
        didSet {
            guard paperTexture != oldValue else { return }
            paperTile = paperTexture.makeTile()
            needsDisplay = true
        }
    }
    private var paperTile: NSColor?

    // Leaves the background to the planet behind the page.
    var isOverSky = false {
        didSet { if isOverSky != oldValue { needsDisplay = true } }
    }

    override var isOpaque: Bool { !isOverSky && super.isOpaque }

    override func drawBackground(in rect: NSRect) {
        if !isOverSky { super.drawBackground(in: rect) }
        if let paperTile {
            paperTile.setFill()
            rect.fill()
        }
    }

    // MARK: Keys

    override func keyDown(with event: NSEvent) {
        if let capital = firstLetterToCapitalize(event) {
            insertText(capital, replacementRange: selectedRange())
        } else if opensSlashMenu(event) {
            showSlashMenu()
        } else {
            super.keyDown(with: event)
        }
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "/" {
            showSlashMenu()
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    private func firstLetterToCapitalize(_ event: NSEvent) -> String? {
        guard prefs.bool(forKey: Setting.autoCapitalize), event.isPlainTyping, let letter = event.characters,
            letter.count == 1, letter.unicodeScalars.allSatisfy(CharacterSet.lowercaseLetters.contains),
            selectedRange() == NSRange(location: string.utf16.count, length: 0),
            string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return nil }
        return letter.uppercased()
    }

    // A slash opens the menu only at the start of a line, so it can still be typed anywhere else.
    private func opensSlashMenu(_ event: NSEvent) -> Bool {
        guard event.characters == "/", event.isPlainTyping else { return false }
        let position = selectedRange().location
        return position == 0 || (string as NSString).character(at: position - 1) == 10
    }

    private func showSlashMenu() {
        guard let menu = makeSlashMenu?() else { return }
        let cursor = firstRect(forCharacterRange: selectedRange(), actualRange: nil)
        menu.popUp(positioning: nil, at: cursor.origin, in: nil)
    }

    // MARK: Mouse

    // Finds the start of the line before AppKit can scroll the page and move the text under the pointer.
    override func mouseDown(with event: NSEvent) {
        let isPlainClick =
            event.clickCount == 1 && event.modifierFlags.intersection([.shift, .command, .option]).isEmpty
        let start = isPlainClick ? lineStart(at: convert(event.locationInWindow, from: nil)) : nil
        super.mouseDown(with: event)
        if let start, selectedRange().length == 0, start <= string.utf16.count {
            setSelectedRange(NSRange(location: start, length: 0), affinity: .downstream, stillSelecting: false)
        }
    }

    // The first character of a line, when the point is at or before its left edge.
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
        let first = (string as NSString).substring(with: NSRange(location: start, length: 1))
        return first.rangeOfCharacter(from: .letters) == nil ? nil : start
    }

    // insertText may autocorrect. Words the writer already wrote go in exactly as they are.
    func insertAsWritten(_ words: String, at range: NSRange) {
        guard shouldChangeText(in: range, replacementString: words) else { return }
        textStorage?.replaceCharacters(in: range, with: NSAttributedString(string: words, attributes: typingAttributes))
        didChangeText()
        setSelectedRange(NSRange(location: range.location + words.utf16.count, length: 0))
    }

    // MARK: Typewriter scrolling

    func goTo(_ position: Int) {
        setSelectedRange(NSRange(location: min(max(0, position), string.utf16.count), length: 0))
        scrollRangeToVisible(selectedRange())
        centerLine()
    }

    // Keeps the line being written in the middle of the window.
    func centerLine() {
        guard prefs.bool(forKey: Setting.typewriterScrolling), let layout = layoutManager,
            let container = textContainer, let scroll = enclosingScrollView
        else { return }
        layout.ensureLayout(for: container)
        let line = cursorLine(in: layout)
        // On the first line the title stays in the middle instead.
        let isFirstLine = line.minY < 1
        let offset = isFirstLine ? 0 : max(0, textContainerOrigin.y + line.midY - scroll.contentSize.height / 2)
        scroll.contentView.scroll(to: NSPoint(x: 0, y: offset))
        scroll.reflectScrolledClipView(scroll.contentView)
    }

    private func cursorLine(in layout: NSLayoutManager) -> NSRect {
        let length = string.utf16.count
        guard length > 0 else { return .zero }
        let position = selectedRange().location
        if position == length && !layout.extraLineFragmentRect.isEmpty { return layout.extraLineFragmentRect }
        let glyph = layout.glyphIndexForCharacter(at: min(position, length - 1))
        return layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
    }
}

extension NSEvent {
    fileprivate var isPlainTyping: Bool { modifierFlags.intersection([.command, .control, .option]).isEmpty }
}
