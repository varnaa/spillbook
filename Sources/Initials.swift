import Cocoa

// Big first letters and the cursive signature. They change how a paragraph is drawn, never its text.
extension Workspace {
    var selectedParagraph: Int {
        (editor.string as NSString).paragraphStart(at: editor.selectedRange().location)
    }

    var initialEnabled: Bool { initialPositions(for: currentID).contains(selectedParagraph) }

    func initialPositions(for id: String) -> [Int] {
        if let saved: [Int] = prefs.entry(id, in: Setting.initials) { return saved }
        // Early versions had one choice for the whole page. It belongs to the first paragraph.
        return prefs.entry(id, in: Setting.pageWideInitials) == true ? [0] : []
    }

    func saveInitialPositions(_ positions: [Int]) {
        prefs.setEntry(Array(Set(positions)).sorted(), currentID, in: Setting.initials)
    }

    @objc func toggleInitial() {
        let positions = initialPositions(for: currentID)
        let paragraph = selectedParagraph
        saveInitialPositions(
            positions.contains(paragraph) ? positions.filter { $0 != paragraph } : positions + [paragraph])
        apply()
    }

    private var signaturePosition: Int? {
        pageStyle(.signature) == "Off" ? nil : prefs.entry(currentID, in: Setting.signatures)
    }

    func moveStyledParagraphs(with edit: TextEdit) {
        let positions = initialPositions(for: currentID)
        let moved = positions.compactMap(edit.movedParagraph)
        if moved != positions { saveInitialPositions(moved) }
        if let signaturePosition {
            prefs.setEntry(edit.movedParagraph(signaturePosition), currentID, in: Setting.signatures)
        }
    }

    func styleText() {
        guard let storage = editor.textStorage else { return }
        storage.beginEditing()
        storage.addAttributes(
            [.font: bodyFont, .foregroundColor: theme.ink], range: NSRange(location: 0, length: storage.length))
        styleInitials(in: storage)
        styleSignature(in: storage)
        storage.endEditing()
        editor.typingAttributes[.font] = bodyFont
    }

    private func styleInitials(in storage: NSTextStorage) {
        let size = bodyFont.pointSize * 1.8
        var look: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "Baskerville-Bold", size: size) ?? .boldSystemFont(ofSize: size)
        ]
        if let gem = gems.first(where: { $0.name == pageStyle(.illumination) }) {
            look[.foregroundColor] = NSColor(rgb: gem.rgb)
        }
        for position in initialPositions(for: currentID) {
            if let letter = firstLetter(ofParagraphAt: position) { storage.addAttributes(look, range: letter) }
        }
    }

    private func firstLetter(ofParagraphAt position: Int) -> NSRange? {
        guard let paragraph = paragraphRange(at: position) else { return nil }
        let letter = (editor.string as NSString).rangeOfCharacter(from: .letters, options: [], range: paragraph)
        return letter.location == NSNotFound ? nil : letter
    }

    private func styleSignature(in storage: NSTextStorage) {
        guard let signaturePosition, let paragraph = paragraphRange(at: signaturePosition) else { return }
        let cursive = NSFont(name: "SnellRoundhand", size: bodyFont.pointSize * 1.35) ?? bodyFont
        storage.addAttribute(.font, value: cursive, range: paragraph)
    }

    private func paragraphRange(at position: Int) -> NSRange? {
        let text = editor.string as NSString
        guard (0..<text.length).contains(position) else { return nil }
        return text.paragraphRange(for: NSRange(location: position, length: 0))
    }
}
