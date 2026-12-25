import Cocoa

// Titles are kept in one file beside the drafts, so a page's own file holds nothing but its text.
extension Workspace {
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

    func saveTitles() {
        guard !titlesAreProtected else { return }
        do { try JSONEncoder().encode(titles).write(to: indexURL, options: .atomic) } catch {
            NSAlert(error: error).runModal()
        }
    }
}
