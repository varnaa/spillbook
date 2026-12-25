import Cocoa

// A highlighter colour can be given a meaning, and everything marked with it can be read in one place.
struct Passage {
    let page: String
    let location: Int
    let text: String
}

extension Workspace {
    func meaning(of colour: HighlightColour) -> String {
        prefs.entry(colour.name, in: Setting.colourMeanings) ?? ""
    }

    func setMeaning(_ meaning: String, of colour: HighlightColour) {
        let trimmed = meaning.trimmingCharacters(in: .whitespacesAndNewlines)
        prefs.setEntry(trimmed.isEmpty ? nil : trimmed, colour.name, in: Setting.colourMeanings)
    }

    func colourTitle(_ colour: HighlightColour) -> String {
        let meaning = meaning(of: colour)
        return meaning.isEmpty ? colour.name : "\(colour.name): \(meaning)"
    }

    @objc func nameColours() {
        let form = ColourNamesForm(meanings: highlightColours.map(meaning(of:)))
        let alert = NSAlert()
        alert.messageText = "Name the Colours"
        alert.accessoryView = form
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = form.fields[0]
        alert.beginSheetModal(for: window) { [weak self] response in
            guard response == .alertFirstButtonReturn else { return }
            for (colour, field) in zip(highlightColours, form.fields) {
                self?.setMeaning(field.stringValue, of: colour)
            }
        }
    }

    @objc func readColour(_ item: NSMenuItem) {
        guard let colour = item.representedObject as? HighlightColour else { return }
        colourReader.show(
            passages(in: colour), title: item.title, colour: NSColor(rgb: colour.rgb), pageTitle: sideTitle,
            beside: window
        ) { [weak self] in self?.goTo($0) }
    }

    // Both sides of every page, newest page first, each in reading order.
    func passages(in colour: HighlightColour) -> [Passage] {
        let fronts = pages.itemArray.compactMap { $0.representedObject as? String }
        return fronts.flatMap { [$0, backID(of: $0)] }.flatMap { passages(in: colour, onPage: $0) }
    }

    private func passages(in colour: HighlightColour, onPage id: String) -> [Passage] {
        let marks = marks(onPage: id).filter { $0.rgb == colour.rgb }.sorted { $0.start < $1.start }
        guard !marks.isEmpty, let text = try? savedText(ofPage: id) as NSString else { return [] }
        return marks.filter { $0.end <= text.length }.map {
            Passage(page: id, location: $0.start, text: text.substring(with: $0.range))
        }
    }

    private func savedText(ofPage id: String) throws -> String {
        id == currentID ? editor.string : try String(contentsOf: file(ofPage: id), encoding: .utf8)
    }

    private func goTo(_ passage: Passage) {
        if passage.page != currentID { openPage(passage.page) }
        guard passage.page == currentID else { return }
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(editor)
        // The page may have become shorter since the list was made.
        editor.goTo(passage.location)
    }
}

// One row for each colour: its swatch, its name and a field for what it means.
private final class ColourNamesForm: NSView {
    private(set) var fields: [NSTextField] = []
    private static let rowHeight: CGFloat = 32

    init(meanings: [String]) {
        super.init(frame: NSRect(x: 0, y: 0, width: 270, height: Self.rowHeight * CGFloat(meanings.count)))
        for (row, (colour, meaning)) in zip(highlightColours, meanings).enumerated() {
            addRow(colour, meaning, y: bounds.height - CGFloat(row + 1) * Self.rowHeight + 4)
        }
        for (field, next) in zip(fields, fields.dropFirst()) { field.nextKeyView = next }
    }

    required init?(coder: NSCoder) { nil }

    private func addRow(_ colour: HighlightColour, _ meaning: String, y: CGFloat) {
        let swatch = NSImageView(frame: NSRect(x: 0, y: y + 4, width: 18, height: 14))
        swatch.image = colour.swatch
        let name = NSTextField(labelWithString: colour.name)
        name.frame = NSRect(x: 26, y: y + 2, width: 74, height: 18)
        let field = NSTextField(frame: NSRect(x: 104, y: y, width: 166, height: 24))
        field.stringValue = meaning
        field.setAccessibilityLabel("Meaning of \(colour.name)")
        for view in [swatch, name, field] { addSubview(view) }
        fields.append(field)
    }
}
