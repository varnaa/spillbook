import Cocoa

// Stray thoughts, kept with the page but never part of its text or its export.
extension Workspace {
    var pocket: [String] { pocket(ofPage: frontID) }

    private func pocket(ofPage id: String) -> [String] { prefs.entry(id, in: Setting.pockets) ?? [] }

    func addToPocket(_ thought: String, ofPage id: String) {
        prefs.setEntry(pocket(ofPage: id) + [thought], id, in: Setting.pockets)
    }

    @objc func pocketThought() {
        let page = frontID
        openNote("Tuck a thought away") { [weak self] in self?.addToPocket($0, ofPage: page) }
    }

    // Moves the thought onto the page. It leaves the pocket only once it is in the text.
    @objc func takeFromPocket(_ item: NSMenuItem) {
        guard let thought = item.representedObject as? String else { return }
        editor.insertAsWritten(thought, at: editor.selectedRange())
        removeFromPocket(thought, ofPage: frontID)
    }

    // Undo has to give the thought back, or it would be neither on the page nor in the pocket.
    private func removeFromPocket(_ thought: String, ofPage id: String) {
        var rest = pocket(ofPage: id)
        guard let index = rest.firstIndex(of: thought) else { return }
        rest.remove(at: index)
        prefs.setEntry(rest.isEmpty ? nil : rest, id, in: Setting.pockets)
        editor.undoManager?.registerUndo(withTarget: self) { $0.returnToPocket(thought, ofPage: id) }
    }

    private func returnToPocket(_ thought: String, ofPage id: String) {
        addToPocket(thought, ofPage: id)
        editor.undoManager?.registerUndo(withTarget: self) { $0.removeFromPocket(thought, ofPage: id) }
    }

    func openNote(_ prompt: String, keep: @escaping (String) -> Void) {
        cursorNote.open(in: editor, prompt: prompt, ink: theme.ink, paper: theme.paper, keep: keep)
    }
}
