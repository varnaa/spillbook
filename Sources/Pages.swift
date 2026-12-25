import Cocoa

// Each page is a file in the drafts folder. Its id is the name of the file.
extension Workspace {
    var currentID: String { prefs.string(forKey: Setting.openPage)! }

    // The saved id comes from a settings file. One that leads out of the drafts folder must never be opened or saved.
    func isPageID(_ id: String) -> Bool {
        id == (id as NSString).lastPathComponent && [".md", ".md.back"].contains(where: id.hasSuffix)
    }

    func startNewID() { prefs.set(UUID().uuidString + ".md", forKey: Setting.openPage) }

    func file(ofPage id: String) -> URL { drafts.appendingPathComponent(id) }

    // MARK: Moving between pages

    // Finishes whatever is going on and saves the page. False when it could not be saved, and then it must stay open.
    func leavePage() -> Bool {
        cursorNote.dismiss()
        speech.stopSpeaking(at: .immediate)
        return savePage()
    }

    func openPage(_ id: String) {
        guard leavePage() else { return }
        do {
            let text = try String(contentsOf: file(ofPage: id), encoding: .utf8)
            prefs.set(id, forKey: Setting.openPage)
            show(text)
            refreshPages()
            pickUpThread()
            window.makeFirstResponder(editor)
        } catch {
            refreshPages()
            NSAlert(error: error).runModal()
        }
    }

    @discardableResult func startPage(title: String, text: String) -> Bool {
        guard leavePage() else { return false }
        startNewID()
        titles[currentID] = title
        saveTitles()
        show(text)
        savePage()
        refreshPages()
        threadCue.hide()
        return true
    }

    func show(_ text: String) {
        editor.string = text
        editor.undoManager?.removeAllActions()
        editor.setSelectedRange(NSRange(location: text.utf16.count, length: 0))
        apply()
    }

    @objc func newPage() {
        setHeaderVisible(true)
        if startPage(title: "Untitled", text: "") { window.makeFirstResponder(titleField) }
    }

    @objc func selectPage() {
        guard let id = pages.selectedItem?.representedObject as? String, id != currentID else { return }
        openPage(id)
    }

    // Newest first. Two pages with the same title are told apart by a number.
    func refreshPages() {
        pages.removeAllItems()
        var uses: [String: Int] = [:]
        for id in savedPages() {
            let title = pageTitle(id)
            uses[title, default: 0] += 1
            let number = uses[title]!
            pages.menu?.addItem(withTitle: number == 1 ? title : "\(title) (\(number))", action: nil, keyEquivalent: "")
                .representedObject = id
        }
        pages.select(pagesItem(for: frontID))
        titleField.stringValue = isOnBack ? "" : titles[currentID] ?? ""
        titleField.isEditable = !isOnBack
    }

    private func savedPages() -> [String] {
        let files =
            (try? FileManager.default.contentsOfDirectory(
                at: drafts, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        return files.filter { $0.pathExtension == "md" }
            .map { (id: $0.lastPathComponent, changed: $0.modificationDate) }
            .sorted { $0.changed > $1.changed }
            .map(\.id)
    }

    private func pagesItem(for id: String) -> NSMenuItem? {
        pages.itemArray.first { $0.representedObject as? String == id }
    }

    // MARK: Saving

    @objc @discardableResult func savePage() -> Bool {
        do {
            try editor.string.write(to: file(ofPage: currentID), atomically: true, encoding: .utf8)
            hasWarnedAboutSaving = false
            return true
        } catch {
            // Pages save at every key, so a full disk would otherwise bring a warning for each one.
            if !hasWarnedAboutSaving {
                hasWarnedAboutSaving = true
                NSAlert(error: error).runModal()
            }
            return false
        }
    }

    func textDidChange(_ notification: Notification) {
        if window.firstResponder === editor { setHeaderVisible(false) }
        savePage()
        styleText()
        renderMarks()
        editor.centerLine()
        sky.advance()
        dimSkyBehindText()
    }

    func textView(_ textView: NSTextView, shouldChangeTextIn range: NSRange, replacementString: String?) -> Bool {
        // There is no replacement when only the look of the text changes.
        guard textView === editor, let replacementString else { return true }
        let edit = TextEdit(text: editor.string, range: range, replacement: replacementString)
        moveMarks(with: edit)
        moveStyledParagraphs(with: edit)
        followThread(with: edit)
        return true
    }

    // MARK: Titles

    func pageTitle(_ id: String) -> String {
        guard let title = titles[id], !title.isBlank else { return "Untitled" }
        return title
    }

    func controlTextDidChange(_ notification: Notification) {
        guard notification.object as? NSTextField === titleField else { return }
        titles[currentID] = titleField.stringValue
        saveTitles()
        pagesItem(for: currentID)?.title = pageTitle(currentID)
    }

    @objc func renamePage() {
        guard !isOnBack else { return }
        titles[currentID] = titleField.stringValue.isBlank ? "Untitled" : titleField.stringValue
        saveTitles()
        refreshPages()
    }

    // MARK: Import and export

    @objc func importPage() {
        let panel = NSOpenPanel()
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let text = try String(contentsOf: url, encoding: .utf8)
            startPage(title: url.deletingPathExtension().lastPathComponent, text: text)
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    @objc func exportPage() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = pageTitle(frontID).replacingOccurrences(of: "/", with: "-") + ".md"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try editor.string.write(to: url, atomically: true, encoding: .utf8) } catch {
            NSAlert(error: error).runModal()
        }
    }
}

extension URL {
    fileprivate var modificationDate: Date {
        (try? resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
    }
}

extension String {
    var isBlank: Bool { trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}
