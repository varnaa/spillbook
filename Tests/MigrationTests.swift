import Foundation

private let files = FileManager.default

private func write(_ text: String, _ url: URL) {
    try! files.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try! text.write(to: url, atomically: true, encoding: .utf8)
}

private func read(_ url: URL) -> String? { try? String(contentsOf: url, encoding: .utf8) }

// An old folder and settings with made-up writing, and an empty place to carry them to.
private func withMigration(_ body: (Migration) throws -> Void) rethrows {
    let root = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let suite = UUID().uuidString
    let settings = UserDefaults(suiteName: suite)!
    defer {
        settings.removePersistentDomain(forName: suite)
        try? files.removeItem(at: root)
    }
    let migration = Migration(
        oldFolder: root.appendingPathComponent("Old"), newFolder: root.appendingPathComponent("New"),
        oldSettings: ["theme": 4, "draft": "a.md", "marks.a.md": [[0, 4, 255]], "paragraphInitials": ["a.md": [0]]],
        newSettings: settings)
    write("first page", migration.oldFolder.appendingPathComponent("Drafts/a.md"))
    write("{\"a.md\":\"Kept\"}", migration.oldFolder.appendingPathComponent("Page titles.json"))
    try body(migration)
}

func testMigration() {
    test("moving from Clack copies the writing and settings and leaves the old ones alone") {
        try withMigration { migration in
            try migration.run()
            expectEqual(read(migration.newFolder.appendingPathComponent("Drafts/a.md")), "first page")
            expectEqual(read(migration.newFolder.appendingPathComponent("Page titles.json")), "{\"a.md\":\"Kept\"}")
            expectEqual(read(migration.oldFolder.appendingPathComponent("Drafts/a.md")), "first page")
            let settings = migration.newSettings
            expectEqual(settings.integer(forKey: "theme"), 4)
            expectEqual(settings.string(forKey: "draft"), "a.md")
            expectEqual(settings.array(forKey: "marks.a.md") as? [[Int]], [[0, 4, 255]])
            expectEqual(settings.dictionary(forKey: "paragraphInitials") as? [String: [Int]], ["a.md": [0]])
        }
    }

    test("moving happens once") {
        try withMigration { migration in
            try migration.run()
            write("changed later", migration.oldFolder.appendingPathComponent("Drafts/a.md"))
            write("new in old app", migration.oldFolder.appendingPathComponent("Drafts/b.md"))
            migration.newSettings.removeObject(forKey: "theme")
            try migration.run()
            expectEqual(read(migration.newFolder.appendingPathComponent("Drafts/a.md")), "first page")
            expectEqual(read(migration.newFolder.appendingPathComponent("Drafts/b.md")), nil)
            expect(migration.newSettings.object(forKey: "theme") == nil)
        }
    }

    test("with no old app there is nothing to move") {
        try withMigration { migration in
            try files.removeItem(at: migration.oldFolder)
            let empty = Migration(
                oldFolder: migration.oldFolder, newFolder: migration.newFolder, oldSettings: [:],
                newSettings: migration.newSettings)
            try empty.run()
            expect(!files.fileExists(atPath: empty.newFolder.path))
            expect(empty.newSettings.object(forKey: "theme") == nil)
        }
    }

    test("moving never overwrites what is already there") {
        try withMigration { migration in
            write("already here", migration.newFolder.appendingPathComponent("Drafts/a.md"))
            write("{}", migration.newFolder.appendingPathComponent("Page titles.json"))
            migration.newSettings.set(2, forKey: "theme")
            try migration.run()
            expectEqual(read(migration.newFolder.appendingPathComponent("Drafts/a.md")), "already here")
            expectEqual(read(migration.newFolder.appendingPathComponent("Page titles.json")), "{}")
            expectEqual(migration.newSettings.integer(forKey: "theme"), 2)
        }
    }

    test("an interrupted move starts again") {
        try withMigration { migration in
            write("half", migration.newFolder.appendingPathComponent("Drafts.partial/a.md"))
            try migration.run()
            expectEqual(read(migration.newFolder.appendingPathComponent("Drafts/a.md")), "first page")
            expect(!files.fileExists(atPath: migration.newFolder.appendingPathComponent("Drafts.partial").path))
        }
    }

    test("a failed move is reported and tried again next time") {
        withMigration { migration in
            write("a file where the folder should be", migration.newFolder)
            var failed = false
            do { try migration.run() } catch { failed = true }
            expect(failed && !migration.newSettings.bool(forKey: Migration.completedKey))
            expect(migration.newSettings.object(forKey: "theme") == nil)
        }
    }
}
