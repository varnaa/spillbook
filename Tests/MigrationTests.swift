import Foundation

private let files = FileManager.default

private func write(_ text: String, _ url: URL) {
    try! files.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try! text.write(to: url, atomically: true, encoding: .utf8)
}

private func read(_ url: URL) -> String? { try? String(contentsOf: url, encoding: .utf8) }

// A synthetic old folder and settings, with an empty place to carry them to.
private func withMigration(_ body: (Migration) throws -> Void) {
    let root = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let suite = UUID().uuidString
    let settings = UserDefaults(suiteName: suite)!
    defer {
        settings.removePersistentDomain(forName: suite)
        try? files.removeItem(at: root)
    }
    let migration = Migration(
        oldFolder: root.appendingPathComponent("Old"),
        newFolder: root.appendingPathComponent("New"),
        oldSettings: [
            "theme": 4, "draft": "a.md", "pack": "Topre",
            "marks.a.md": [[0, 4, 255]], "paragraphInitials": ["a.md": [0]],
        ],
        newSettings: settings)
    try! body(migration)
}

private func seed(_ migration: Migration) {
    write("first page", migration.oldFolder.appendingPathComponent("Drafts/a.md"))
    write("{\"a.md\":\"Kept\"}", migration.oldFolder.appendingPathComponent("Page titles.json"))
}

func testMigration() {
    withMigration { migration in
        seed(migration)
        try migration.run()
        precondition(read(migration.newFolder.appendingPathComponent("Drafts/a.md")) == "first page")
        precondition(read(migration.newFolder.appendingPathComponent("Page titles.json")) == "{\"a.md\":\"Kept\"}")
        precondition(read(migration.oldFolder.appendingPathComponent("Drafts/a.md")) == "first page")
        precondition(migration.newSettings.integer(forKey: "theme") == 4)
        precondition(migration.newSettings.string(forKey: "draft") == "a.md")
        precondition(migration.newSettings.array(forKey: "marks.a.md") as? [[Int]] == [[0, 4, 255]])
        precondition(migration.newSettings.dictionary(forKey: "paragraphInitials") as? [String: [Int]] == ["a.md": [0]])
        precondition(migration.newSettings.bool(forKey: Migration.completedKey))
        print("PASS migration copies writing and settings")

        write("changed later", migration.oldFolder.appendingPathComponent("Drafts/a.md"))
        write("new in old app", migration.oldFolder.appendingPathComponent("Drafts/b.md"))
        migration.newSettings.set(1, forKey: "theme")
        migration.newSettings.removeObject(forKey: "pack")
        try migration.run()
        precondition(read(migration.newFolder.appendingPathComponent("Drafts/a.md")) == "first page")
        precondition(read(migration.newFolder.appendingPathComponent("Drafts/b.md")) == nil)
        precondition(migration.newSettings.integer(forKey: "theme") == 1)
        precondition(migration.newSettings.string(forKey: "pack") == nil)
        print("PASS migration second run changes nothing")
    }
    withMigration { migration in
        let empty = Migration(
            oldFolder: migration.oldFolder, newFolder: migration.newFolder,
            oldSettings: [:], newSettings: migration.newSettings)
        try empty.run()
        precondition(!files.fileExists(atPath: empty.newFolder.path))
        precondition(empty.newSettings.object(forKey: "theme") == nil)
        print("PASS migration with nothing to carry over")
    }
    withMigration { migration in
        seed(migration)
        write("already here", migration.newFolder.appendingPathComponent("Drafts/a.md"))
        write("{}", migration.newFolder.appendingPathComponent("Page titles.json"))
        migration.newSettings.set(2, forKey: "theme")
        try migration.run()
        precondition(read(migration.newFolder.appendingPathComponent("Drafts/a.md")) == "already here")
        precondition(read(migration.newFolder.appendingPathComponent("Page titles.json")) == "{}")
        precondition(migration.newSettings.integer(forKey: "theme") == 2)
        print("PASS migration never overwrites")
    }
    withMigration { migration in
        // What an interrupted copy leaves behind.
        seed(migration)
        write("half", migration.newFolder.appendingPathComponent("Drafts.partial/a.md"))
        try migration.run()
        precondition(read(migration.newFolder.appendingPathComponent("Drafts/a.md")) == "first page")
        precondition(!files.fileExists(atPath: migration.newFolder.appendingPathComponent("Drafts.partial").path))
        print("PASS migration resumes after interruption")
    }
    withMigration { migration in
        seed(migration)
        write("a file where the folder should be", migration.newFolder)
        var failed = false
        do { try migration.run() } catch { failed = true }
        precondition(failed && !migration.newSettings.bool(forKey: Migration.completedKey))
        precondition(migration.newSettings.object(forKey: "theme") == nil)
        print("PASS migration failure is reported and not marked done")
    }
}
