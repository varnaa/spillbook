import Cocoa

extension Workspace {
    func paragraphStart(at position: Int, in text: NSString) -> Int {
        let pos = min(max(0, position), text.length)
        if pos == text.length && (pos == 0 || text.substring(with: NSRange(location: pos - 1, length: 1)) == "\n") {
            return pos
        }
        return text.paragraphRange(for: NSRange(location: pos, length: 0)).location
    }

    var selectedParagraph: Int {
        paragraphStart(at: editor.selectedRange().location, in: editor.string as NSString)
    }

    func initialPositions(for id: String) -> [Int] {
        if let saved = (prefs.dictionary(forKey: "paragraphInitials") as? [String: [Int]])?[id] { return saved }
        // Preserve the previous page-wide choice on its first paragraph.
        return (prefs.dictionary(forKey: "pageInitials") as? [String: Bool])?[id] == true ? [0] : []
    }

    var initialEnabled: Bool { initialPositions(for: currentID).contains(selectedParagraph) }

    func saveInitialPositions(_ positions: [Int]) {
        var settings = prefs.dictionary(forKey: "paragraphInitials") as? [String: [Int]] ?? [:]
        settings[currentID] = Array(Set(positions)).sorted()
        prefs.set(settings, forKey: "paragraphInitials")
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        guard prefs.string(forKey: "draft") != nil else { return }
        choices.first { $0.title == "Vintage Initial" }?.state = initialEnabled ? .on : .off
    }

    func toggleInitial() {
        var positions = initialPositions(for: currentID)
        let paragraph = selectedParagraph
        if positions.contains(paragraph) {
            positions.removeAll { $0 == paragraph }
        } else {
            positions.append(paragraph)
        }
        saveInitialPositions(positions)
        apply()
    }

    func textView(_ textView: NSTextView, shouldChangeTextIn affectedCharRange: NSRange, replacementString: String?)
        -> Bool
    {
        guard textView === editor, let replacement = replacementString else { return true }
        shiftMarks(affectedCharRange, replacement: replacement)
        let positions = initialPositions(for: currentID)
        guard !positions.isEmpty || pageStyle("signature", defaultValue: "Off") != "Off" else { return true }
        let old = editor.string as NSString
        let updated = old.replacingCharacters(in: affectedCharRange, with: replacement) as NSString
        let end = NSMaxRange(affectedCharRange)
        let delta = (replacement as NSString).length - affectedCharRange.length
        func mapPosition(_ start: Int) -> Int? {
            var next = start
            if affectedCharRange.length == 0 {
                if start > affectedCharRange.location
                    || start == affectedCharRange.location && replacement.contains("\n")
                {
                    next += delta
                }
            } else if start >= end {
                next += delta
            } else if start >= affectedCharRange.location {
                if start > affectedCharRange.location { return nil }
                let removed = old.substring(with: affectedCharRange)
                if removed.contains("\n") && replacement.isEmpty { return nil }
                next = affectedCharRange.location
            }
            return paragraphStart(at: next, in: updated)
        }
        let mapped = positions.compactMap(mapPosition)
        if mapped != positions { saveInitialPositions(mapped) }
        if var signatures = prefs.dictionary(forKey: "signaturePositions") as? [String: Int],
            let position = signatures[currentID]
        {
            signatures[currentID] = mapPosition(position)
            prefs.set(signatures, forKey: "signaturePositions")
        }
        return true
    }

    func updateInitial() {
        guard let storage = editor.textStorage else { return }
        let text = editor.string as NSString
        let font =
            NSFont(name: "Baskerville-Bold", size: bodyFont.pointSize * 1.8)
            ?? NSFont.boldSystemFont(ofSize: bodyFont.pointSize * 1.8)
        storage.beginEditing()
        storage.addAttribute(.font, value: bodyFont, range: NSRange(location: 0, length: storage.length))
        storage.addAttribute(
            .foregroundColor, value: color(themes[prefs.integer(forKey: "theme")].2),
            range: NSRange(location: 0, length: storage.length))
        for start in initialPositions(for: currentID) where start >= 0 && start < text.length {
            let paragraph = text.paragraphRange(for: NSRange(location: start, length: 0))
            let fragment = text.substring(with: paragraph)
            if let letter = fragment.rangeOfCharacter(from: .letters) {
                let local = NSRange(letter, in: fragment)
                storage.addAttribute(
                    .font, value: font,
                    range: NSRange(location: paragraph.location + local.location, length: local.length))
            }
        }
        let illumination = pageStyle("illumination", defaultValue: "Standard")
        if illumination != "Standard" {
            for start in initialPositions(for: currentID) where start >= 0 && start < text.length {
                let paragraph = text.paragraphRange(for: NSRange(location: start, length: 0))
                let fragment = text.substring(with: paragraph)
                if let letter = fragment.rangeOfCharacter(from: .letters) {
                    let local = NSRange(letter, in: fragment)
                    storage.addAttribute(
                        .foregroundColor, value: illumination == "Gold" ? color(0xB48830) : color(0xB6374A),
                        range: NSRange(location: paragraph.location + local.location, length: local.length))
                }
            }
        }
        if pageStyle("signature", defaultValue: "Off") == "Cursive Paragraph",
            let saved = (prefs.dictionary(forKey: "signaturePositions") as? [String: Int])?[currentID], saved >= 0,
            saved < text.length
        {
            let range = text.paragraphRange(for: NSRange(location: min(saved, text.length - 1), length: 0))
            storage.addAttribute(
                .font, value: NSFont(name: "SnellRoundhand", size: bodyFont.pointSize * 1.35) ?? bodyFont, range: range)
        }
        storage.endEditing()
        editor.typingAttributes[.font] = bodyFont
    }
}
