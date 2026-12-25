import Cocoa

extension Workspace {
    var draft: URL { drafts.appendingPathComponent(currentID) }

    func loadTitles(at date: Date = Date()) {
        titlesAreProtected = false
        guard FileManager.default.fileExists(atPath: indexURL.path) else { return }
        do {
            titles = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: indexURL))
        } catch {
            setAsideUnreadableTitles(at: date)
        }
    }

    // Keeps the damaged file for the writer. If it cannot be moved, nothing may be written over it.
    private func setAsideUnreadableTitles(at date: Date) {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let name = "Page titles (unreadable \(formatter.string(from: date))).json"
        do {
            try FileManager.default.moveItem(
                at: indexURL, to: indexURL.deletingLastPathComponent().appendingPathComponent(name))
        } catch {
            titlesAreProtected = true
            NSLog("Spillbook left an unreadable title index in place: %@", error.localizedDescription)
        }
    }

    func persistTitles() {
        guard !titlesAreProtected else { return }
        do { try JSONEncoder().encode(titles).write(to: indexURL, options: .atomic) } catch {
            NSAlert(error: error).runModal()
        }
    }

    var currentID: String { prefs.string(forKey: "draft")! }

    func pageTitle(_ id: String) -> String {
        guard let title = titles[id], !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "Untitled"
        }
        return title
    }

    func refreshPages() {
        let files =
            (try? FileManager.default.contentsOfDirectory(
                at: drafts, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        let sorted = files.filter { $0.pathExtension == "md" }.sorted {
            $0.modificationDate > $1.modificationDate
        }
        pages.removeAllItems()
        var counts = [String: Int]()
        for url in sorted {
            pages.addItem(withTitle: url.lastPathComponent)
            let title = pageTitle(url.lastPathComponent)
            counts[title, default: 0] += 1
            let number = counts[title]!
            pages.lastItem?.title = number == 1 ? title : "\(title) (\(number))"
            pages.lastItem?.representedObject = url.lastPathComponent
        }
        if let item = pages.itemArray.first(where: { $0.representedObject as? String == currentID }) {
            pages.select(item)
        }
        titleField.stringValue = titles[currentID] ?? ""
    }

    func controlTextDidChange(_ notification: Notification) {
        guard notification.object as? NSTextField === titleField else { return }
        titles[currentID] = titleField.stringValue
        persistTitles()
        if let item = pages.itemArray.first(where: { $0.representedObject as? String == currentID }) {
            item.title = pageTitle(currentID)
        }
    }

    @objc func renamePage() {
        titles[currentID] =
            titleField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Untitled" : titleField.stringValue
        persistTitles()
        refreshPages()
    }

    @objc func selectPage() {
        speech.stopSpeaking(at: .immediate)
        guard let id = pages.selectedItem?.representedObject as? String, id != currentID, backup() else { return }
        guard let text = try? String(contentsOf: drafts.appendingPathComponent(id), encoding: .utf8) else {
            refreshPages()
            return
        }
        prefs.set(id, forKey: "draft")
        editor.string = text
        editor.undoManager?.removeAllActions()
        refreshPages()
        apply()
        window.makeFirstResponder(editor)
    }

    @objc func newPage() {
        speech.stopSpeaking(at: .immediate)
        setHeaderVisible(true)
        guard backup() else { return }
        freshID()
        editor.string = ""
        editor.undoManager?.removeAllActions()
        titles[currentID] = "Untitled"
        persistTitles()
        backup()
        refreshPages()
        apply()
        window.makeFirstResponder(titleField)
    }

    func freshID() { prefs.set(UUID().uuidString + ".md", forKey: "draft") }

    @discardableResult func backup() -> Bool {
        do {
            try editor.string.write(to: draft, atomically: true, encoding: .utf8)
            failed = false
            return true
        } catch {
            if !failed {
                failed = true
                NSAlert(error: error).runModal()
            }
            return false
        }
    }

    func textDidChange(_ notification: Notification) {
        if window.firstResponder === editor { setHeaderVisible(false) }
        backup()
        updateInitial()
        renderMarks()
        editor.centerLine()
    }

    func replace(_ value: String, url: URL?) {
        speech.stopSpeaking(at: .immediate)
        guard backup() else { return }
        freshID()
        titles[currentID] = url?.deletingPathExtension().lastPathComponent ?? "Untitled"
        persistTitles()
        editor.string = value
        editor.undoManager?.removeAllActions()
        backup()
        refreshPages()
        apply()
    }

    func exportPage() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = pageTitle(currentID).replacingOccurrences(of: "/", with: "-") + ".md"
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
