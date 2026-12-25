import Cocoa

struct HighlightColour {
    let name: String
    let rgb: Int

    var swatch: NSImage {
        NSImage(size: NSSize(width: 18, height: 14), flipped: false) { rect in
            NSColor(rgb: rgb).setFill()
            NSBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 2), xRadius: 3, yRadius: 3).fill()
            return true
        }
    }
}

let highlightColours = [
    HighlightColour(name: "Lagoon", rgb: 0x56C8DB), HighlightColour(name: "Rose", rgb: 0xF38FBA),
    HighlightColour(name: "Honey", rgb: 0xFFCA46), HighlightColour(name: "Sage", rgb: 0x83C798),
    HighlightColour(name: "Lavender", rgb: 0xB49AEC),
]

// One highlighted stretch of a page. It is saved as three numbers beside the page, so the text stays plain.
struct Mark: Equatable {
    let start: Int
    let end: Int
    let rgb: Int

    var range: NSRange { NSRange(location: start, length: end - start) }
    var saved: [Int] { [start, end, rgb] }

    init(start: Int, end: Int, rgb: Int) {
        self.start = start
        self.end = end
        self.rgb = rgb
    }

    init?(saved: [Int]) {
        guard saved.count == 3, saved[0] >= 0, saved[1] > saved[0] else { return nil }
        self.init(start: saved[0], end: saved[1], rgb: saved[2])
    }

    // What is left of the mark on either side of a range.
    func outside(_ range: NSRange) -> [Mark] {
        var rest: [Mark] = []
        if start < range.location { rest.append(Mark(start: start, end: min(end, range.location), rgb: rgb)) }
        if end > NSMaxRange(range) { rest.append(Mark(start: max(start, NSMaxRange(range)), end: end, rgb: rgb)) }
        return rest
    }
}

extension Workspace {
    var marks: [Mark] {
        get { marks(onPage: currentID) }
        set { prefs.set(newValue.map(\.saved), forKey: Setting.marks(onPage: currentID)) }
    }

    func marks(onPage id: String) -> [Mark] {
        (prefs.array(forKey: Setting.marks(onPage: id)) as? [[Int]] ?? []).compactMap(Mark.init(saved:))
    }

    @objc func highlight(_ item: NSMenuItem) {
        guard let colour = item.representedObject as? HighlightColour, let range = rangeToHighlight else { return }
        marks =
            marks.flatMap { $0.outside(range) }
            + [Mark(start: range.location, end: NSMaxRange(range), rgb: colour.rgb)]
        finishHighlighting(range)
    }

    @objc func removeHighlight() {
        guard let range = rangeToHighlight else { return }
        marks = marks.flatMap { $0.outside(range) }
        finishHighlighting(range)
    }

    private func finishHighlighting(_ range: NSRange) {
        renderMarks()
        editor.setSelectedRange(NSRange(location: NSMaxRange(range), length: 0))
    }

    // The selected words, or the whole paragraph the cursor is in without its line break.
    private var rangeToHighlight: NSRange? {
        let selection = editor.selectedRange()
        guard selection.length == 0 else { return selection }
        let text = editor.string as NSString
        var start = 0
        var end = 0
        text.getParagraphStart(&start, end: nil, contentsEnd: &end, for: selection)
        return end > start ? NSRange(location: start, length: end - start) : nil
    }

    func moveMarks(with edit: TextEdit) {
        let old = marks
        let moved = old.compactMap { edit.moved($0) }
        if moved != old { marks = moved }
    }

    func renderMarks() {
        guard let layout = editor.layoutManager else { return }
        let length = editor.string.utf16.count
        layout.removeTemporaryAttribute(.backgroundColor, forCharacterRange: NSRange(location: 0, length: length))
        let opacity: CGFloat = theme.paper.isDark ? 0.26 : 0.44
        for mark in marks where mark.end <= length {
            layout.addTemporaryAttribute(
                .backgroundColor, value: NSColor(rgb: mark.rgb).withAlphaComponent(opacity),
                forCharacterRange: mark.range)
        }
    }
}
