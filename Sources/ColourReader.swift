import Cocoa

// A reading window for one highlighter colour. Clicking a passage goes back to where it was written.
final class ColourReader: NSObject, NSTextViewDelegate {
    let scroll = NSTextView.scrollableTextView()
    private lazy var panel = makePanel()
    private var passages: [Passage] = []
    var open: ((Passage) -> Void)?

    var isVisible: Bool { panel.isVisible }

    var text: NSTextView { scroll.documentView as! NSTextView }

    override init() {
        super.init()
        text.delegate = self
        text.isEditable = false
        text.textContainerInset = NSSize(width: 22, height: 22)
        text.linkTextAttributes = [.cursor: NSCursor.pointingHand]
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 520),
            styleMask: [.titled, .closable, .resizable, .utilityWindow], backing: .buffered, defer: true)
        panel.isReleasedWhenClosed = false
        panel.contentView = scroll
        return panel
    }

    func show(
        _ passages: [Passage], title: String, colour: NSColor, pageTitle: (String) -> String,
        beside window: NSWindow, open: @escaping (Passage) -> Void
    ) {
        self.open = open
        fill(with: passages, colour: colour, pageTitle: pageTitle)
        panel.title = title
        if !panel.isVisible {
            panel.setFrameTopLeftPoint(NSPoint(x: window.frame.maxX - 420, y: window.frame.maxY - 60))
        }
        panel.makeKeyAndOrderFront(nil)
    }

    // The title of each page, then the passages from it.
    func fill(with passages: [Passage], colour: NSColor, pageTitle: (String) -> String) {
        self.passages = passages
        let content = NSMutableAttributedString()
        var page: String?
        for (index, passage) in passages.enumerated() {
            if passage.page != page {
                page = passage.page
                content.append(line(pageTitle(passage.page), [.font: NSFont.boldSystemFont(ofSize: 13)]))
            }
            content.append(line(passage.text, [.link: index, .backgroundColor: colour.withAlphaComponent(0.3)]))
        }
        if passages.isEmpty { content.append(line("Nothing is marked in this colour yet.")) }
        text.textStorage?.setAttributedString(content)
    }

    private func line(_ words: String, _ look: [NSAttributedString.Key: Any] = [:]) -> NSAttributedString {
        let spacing = NSMutableParagraphStyle()
        spacing.lineSpacing = 5
        spacing.paragraphSpacing = 14
        let plain: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "Georgia", size: 17) ?? .systemFont(ofSize: 17),
            .foregroundColor: NSColor.labelColor, .paragraphStyle: spacing,
        ]
        let line = NSMutableAttributedString(string: words + "\n", attributes: plain)
        line.addAttributes(look, range: NSRange(location: 0, length: words.utf16.count))
        return line
    }

    func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
        guard let index = link as? Int, passages.indices.contains(index) else { return false }
        open?(passages[index])
        return true
    }
}
