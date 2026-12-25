import Cocoa

final class TitleEditor: NSTextView {
    var ink = NSColor.textColor {
        didSet { applySelectionColor() }
    }

    private func applySelectionColor() {
        insertionPointColor = ink
        selectedTextAttributes = [.backgroundColor: ink.withAlphaComponent(0.28), .foregroundColor: ink]
    }

    override func becomeFirstResponder() -> Bool {
        let focused = super.becomeFirstResponder()
        applySelectionColor()
        return focused
    }
}

final class ChapterTitle: NSTextField {
    weak var bodyEditor: NSTextView?

    private func clearInactiveSelection() {
        guard let bodyEditor else { return }
        let selection = bodyEditor.selectedRange()
        if selection.length > 0 {
            bodyEditor.setSelectedRange(NSRange(location: NSMaxRange(selection), length: 0))
        }
    }

    override func becomeFirstResponder() -> Bool {
        clearInactiveSelection()
        return super.becomeFirstResponder()
    }

    override func mouseDown(with event: NSEvent) {
        clearInactiveSelection()
        super.mouseDown(with: event)
    }
}
