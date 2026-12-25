import Cocoa

// A one-line box that opens under the cursor, inside the page. Return or a click elsewhere keeps the line,
// Escape drops it, and writing continues from the same place.
final class CursorNote: NSView, NSTextFieldDelegate {
    private let field = NSTextField()
    private var keep: ((String) -> Void)?
    private weak var editor: NSTextView?

    // Its own undo, or Command-Z in an empty box would undo writing on the page behind it.
    private let ownUndo = UndoManager()
    override var undoManager: UndoManager? { ownUndo }

    var isOpen: Bool { superview != nil }

    init() {
        super.init(frame: NSRect(x: 0, y: 0, width: 380, height: 46))
        wantsLayer = true
        layer?.cornerRadius = 8
        field.frame = NSRect(x: 14, y: 10, width: 352, height: 26)
        field.autoresizingMask = [.width]
        field.font = .systemFont(ofSize: 17)
        field.focusRingType = .none
        field.isBordered = false
        field.drawsBackground = false
        field.cell?.isScrollable = true
        field.cell?.wraps = false
        field.delegate = self
        addSubview(field)
    }

    required init?(coder: NSCoder) { nil }

    func open(in editor: NSTextView, prompt: String, ink: NSColor, paper: NSColor, keep: @escaping (String) -> Void) {
        guard let window = editor.window else { return }
        close(keeping: true)
        self.editor = editor
        layer?.backgroundColor = ink.cgColor
        field.textColor = paper
        field.stringValue = ""
        ownUndo.removeAllActions()
        field.placeholderAttributedString = NSAttributedString(
            string: prompt, attributes: [.foregroundColor: paper.withAlphaComponent(0.8), .font: field.font!])
        editor.scrollRangeToVisible(editor.selectedRange())
        place()
        editor.addSubview(self)
        window.makeFirstResponder(field)
        (field.currentEditor() as? NSTextView)?.insertionPointColor = paper
        // Set last: taking the focus from the field of an earlier note must not count as closing this one.
        self.keep = keep
    }

    // Just under the cursor's line, or above it when that would be below the window.
    func place() {
        guard let editor, let window = editor.window else { return }
        let cursor = NSRange(location: NSMaxRange(editor.selectedRange()), length: 0)
        let line = editor.convert(
            window.convertFromScreen(editor.firstRect(forCharacterRange: cursor, actualRange: nil)), from: nil)
        let visible = editor.visibleRect
        let gap: CGFloat = 12
        frame.size.width = min(380, visible.width - 2 * gap)
        let below = line.maxY + gap
        let isRoomBelow = below + frame.height <= visible.maxY
        frame.origin = NSPoint(
            x: max(gap, min(line.minX, visible.maxX - frame.width - gap)),
            y: isRoomBelow ? below : max(visible.minY, line.minY - gap - frame.height))
    }

    // Without this a click on the edge of the box would move the cursor in the page behind it.
    override func mouseDown(with event: NSEvent) {}

    private func close(keeping: Bool) {
        guard isOpen else { return }
        let line = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let keep = self.keep
        self.keep = nil
        removeFromSuperview()
        if keeping && !line.isEmpty { keep?(line) }
        if let editor { editor.window?.makeFirstResponder(editor) }
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy command: Selector) -> Bool {
        switch command {
        case #selector(NSResponder.insertNewline(_:)): close(keeping: true)
        case #selector(NSResponder.cancelOperation(_:)): close(keeping: false)
        default: return false
        }
        return true
    }

    func controlTextDidEndEditing(_ notification: Notification) {
        if keep != nil { close(keeping: true) }
    }

    func dismiss() { close(keeping: true) }
}
