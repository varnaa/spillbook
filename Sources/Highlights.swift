import Cocoa

extension Workspace {
    private var marksKey: String { "marks." + currentID }

    var marks: [[Int]] {
        get {
            (prefs.array(forKey: marksKey) as? [[Int]] ?? []).filter { $0.count == 3 && $0[0] >= 0 && $0[1] > $0[0] }
        }
        set { prefs.set(newValue, forKey: marksKey) }
    }

    func addInkMenu(_ menu: NSMenu) {
        let highlighter = NSMenu(title: "Highlighter")
        menu.addItem(withTitle: "Highlighter", action: nil, keyEquivalent: "").submenu = highlighter
        for (title, rgb) in [
            ("Lagoon", 0x56C8DB), ("Rose", 0xF38FBA), ("Honey", 0xFFCA46), ("Sage", 0x83C798), ("Lavender", 0xB49AEC),
            ("Remove Highlight", 0),
        ] {
            let item = highlighter.addItem(withTitle: title, action: #selector(highlight(_:)), keyEquivalent: "")
            item.target = self
            item.tag = rgb
            if rgb != 0 {
                item.image = NSImage(size: NSSize(width: 18, height: 14), flipped: false) { rect in
                    color(rgb).setFill()
                    NSBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 2), xRadius: 3, yRadius: 3).fill()
                    return true
                }
            }
        }
        let sound = NSMenu(title: "Typing Feel")
        menu.addItem(withTitle: "Typing Feel", action: nil, keyEquivalent: "").submenu = sound
        for name in ["Natural", "Original"] {
            let item = sound.addItem(withTitle: name, action: #selector(typingFeel(_:)), keyEquivalent: "")
            item.target = self
            item.state = (name == "Natural") == audio.natural ? .on : .off
        }
    }

    @objc private func typingFeel(_ item: NSMenuItem) {
        audio.natural = item.title == "Natural"
        prefs.set(!audio.natural, forKey: "originalClicks")
    }

    @objc func highlight(_ item: NSMenuItem) {
        var range = editor.selectedRange()
        let text = editor.string as NSString
        if range.length == 0 {
            guard range.location < text.length else { return }
            range = text.paragraphRange(for: range)
            while range.length > 0 && [10, 13].contains(text.character(at: NSMaxRange(range) - 1)) { range.length -= 1 }
        }
        guard range.length > 0 else { return }
        var next = [[Int]]()
        for mark in marks {
            if mark[0] < range.location { next.append([mark[0], min(mark[1], range.location), mark[2]]) }
            if mark[1] > NSMaxRange(range) { next.append([max(mark[0], NSMaxRange(range)), mark[1], mark[2]]) }
        }
        if item.tag != 0 { next.append([range.location, NSMaxRange(range), item.tag]) }
        marks = next
        renderMarks()
        editor.setSelectedRange(NSRange(location: NSMaxRange(range), length: 0))
    }

    func shiftMarks(_ edit: NSRange, replacement: String) {
        let old = marks
        guard !old.isEmpty else { return }
        let delta = replacement.utf16.count - edit.length
        let start = edit.location
        let end = NSMaxRange(edit)
        var next = [[Int]]()
        for mark in old {
            let a = mark[0]
            let b = mark[1]
            let ink = mark[2]
            if b <= start {
                next.append(mark)
            } else if a >= end {
                next.append([a + delta, b + delta, ink])
            } else if a < start && b > end {
                next.append([a, b + delta, ink])
            } else if a < start {
                next.append([a, start, ink])
            } else if b > end {
                next.append([end + delta, b + delta, ink])
            }
        }
        if next != old { marks = next }
    }

    func renderMarks() {
        guard let layout = editor.layoutManager else { return }
        let length = editor.string.utf16.count
        layout.removeTemporaryAttribute(.backgroundColor, forCharacterRange: NSRange(location: 0, length: length))
        let opacity: CGFloat = editor.backgroundColor.brightnessComponent < 0.5 ? 0.26 : 0.44
        for mark in marks where mark[1] <= length {
            layout.addTemporaryAttribute(
                .backgroundColor, value: color(mark[2]).withAlphaComponent(opacity),
                forCharacterRange: NSRange(location: mark[0], length: mark[1] - mark[0]))
        }
    }
}
