import Foundation

// The app was called Clack. On the first launch under the new name this copies the writing and
// settings across. The old folder and settings are only read, so the old app still works.
struct Migration {
    let oldFolder: URL
    let newFolder: URL
    let oldSettings: [String: Any]
    let newSettings: UserDefaults

    static let completedKey = "migratedFromClack"

    static var standard: Migration {
        Migration(
            oldFolder: applicationSupport.appendingPathComponent("Clack"),
            newFolder: applicationSupport.appendingPathComponent("Spillbook"),
            oldSettings: UserDefaults.standard.persistentDomain(forName: "com.varnaa.Clack") ?? [:],
            newSettings: prefs)
    }

    // Safe to run again after an interruption: nothing existing is replaced,
    // and the completion mark is written last.
    func run() throws {
        guard !newSettings.bool(forKey: Self.completedKey) else { return }
        try copyIfMissing("Drafts")
        try copyIfMissing("Page titles.json")
        for (key, value) in oldSettings where newSettings.object(forKey: key) == nil {
            newSettings.set(value, forKey: key)
        }
        newSettings.set(true, forKey: Self.completedKey)
    }

    // Copies beside the destination first, then renames, so a half copy is never mistaken for a whole one.
    private func copyIfMissing(_ name: String) throws {
        let files = FileManager.default
        let source = oldFolder.appendingPathComponent(name)
        let destination = newFolder.appendingPathComponent(name)
        guard files.fileExists(atPath: source.path), !files.fileExists(atPath: destination.path) else { return }
        let partial = newFolder.appendingPathComponent(name + ".partial")
        try files.createDirectory(at: newFolder, withIntermediateDirectories: true)
        if files.fileExists(atPath: partial.path) { try files.removeItem(at: partial) }
        try files.copyItem(at: source.resolvingSymlinksInPath(), to: partial)
        try files.moveItem(at: partial, to: destination)
    }
}
