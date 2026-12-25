import Cocoa

// Every page has a plain reverse side. It is a draft of its own beside the front, so both save as you type.
// Its file does not end in .md, which keeps it out of the page list.
extension Workspace {
    private static let backSuffix = ".back"

    var isOnBack: Bool { isBack(currentID) }

    var frontID: String { frontID(of: currentID) }

    func backID(of front: String) -> String { front + Self.backSuffix }

    private func isBack(_ id: String) -> Bool { id.hasSuffix(Self.backSuffix) }

    private func frontID(of id: String) -> String { isBack(id) ? String(id.dropLast(Self.backSuffix.count)) : id }

    func sideTitle(_ id: String) -> String {
        isBack(id) ? pageTitle(frontID(of: id)) + ", back of the page" : pageTitle(id)
    }

    @objc func turnPageOver() {
        if isOnBack {
            openPage(frontID)
            return
        }
        let back = backID(of: currentID)
        if !FileManager.default.fileExists(atPath: file(ofPage: back).path) {
            do { try "".write(to: file(ofPage: back), atomically: true, encoding: .utf8) } catch {
                NSAlert(error: error).runModal()
                return
            }
        }
        openPage(back)
    }

    // Copies the selected words, or the line the cursor is on, to the end of the front. The back keeps them.
    @objc func liftToFront() {
        guard isOnBack else { return }
        let text = editor.string as NSString
        let selection = editor.selectedRange()
        let range = selection.length > 0 ? selection : text.paragraphRange(for: selection)
        let line = text.substring(with: range).trimmingCharacters(in: .newlines)
        guard !line.isEmpty else { return }
        turnPageOver()
        guard !isOnBack else { return }
        let gap = editor.string.isEmpty || editor.string.hasSuffix("\n") ? "" : "\n"
        // The line arrives without the writer typing, so a thread left on the front still waits to be picked up.
        let waiting = thread
        editor.insertAsWritten(gap + line, at: NSRange(location: editor.string.utf16.count, length: 0))
        thread = waiting
        if waiting != nil { pickUpThread() }
    }
}
