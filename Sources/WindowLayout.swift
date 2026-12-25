import Cocoa

extension Workspace {
    func windowWillReturnFieldEditor(_ sender: NSWindow, to client: Any?) -> Any? {
        guard client as? ChapterTitle === titleField else { return nil }
        titleEditor.isFieldEditor = true
        titleEditor.isRichText = false
        titleEditor.focusRingType = .none
        titleEditor.font = titleField.font
        titleEditor.alignment = .center
        return titleEditor
    }

    func setHeaderVisible(_ visible: Bool) {
        header.alphaValue = visible ? 1 : 0
    }

    func resize() {
        let size = scroll.contentSize
        editor.minSize = size
        let gap: CGFloat = dividerField.isHidden ? 32 : 58
        let inset =
            prefs.bool(forKey: Setting.typewriterScrolling)
            ? max(85, size.height / 2 + gap - header.bounds.height / 2) : 53 + gap
        editor.textContainerInset = NSSize(width: max(22, (size.width - 760) / 2), height: inset)
        editor.sizeToFit()
        let width = min(760, max(100, size.width - 44))
        titleField.frame = NSRect(x: (editor.bounds.width - width) / 2, y: inset - gap - 24, width: width, height: 48)
        dividerField.frame = NSRect(x: (editor.bounds.width - width) / 2, y: inset - 34, width: width, height: 22)
        editor.centerLine()
        dimSkyBehindText()
        if cursorNote.isOpen { cursorNote.place() }
    }

    func windowDidResize(_ notification: Notification) { resize() }
}
