import Foundation

func testTitles() {
    let files = FileManager.default
    let folder = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let index = folder.appendingPathComponent("Page titles.json")
    try! files.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? files.removeItem(at: folder) }

    func contents(_ url: URL) -> String? { try? String(contentsOf: url, encoding: .utf8) }
    func loadThenSaveATitle() {
        let workspace = Workspace(drafts: folder, indexURL: index)
        workspace.loadTitles(at: Date(timeIntervalSince1970: 0))
        workspace.titles["a.md"] = "New title"
        workspace.saveTitles()
    }
    func filesSetAside() throws -> [URL] {
        try files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("Page titles (unreadable ") }
    }

    test("a title file that cannot be read is set aside") {
        try "damaged".write(to: index, atomically: true, encoding: .utf8)
        loadThenSaveATitle()
        expectEqual(try filesSetAside().map(contents), ["damaged"])
        expectEqual(contents(index), "{\"a.md\":\"New title\"}")
    }

    test("a title file that cannot be set aside is never written over") {
        // The same moment as before, so the name is taken and the move fails.
        try "damaged again".write(to: index, atomically: true, encoding: .utf8)
        loadThenSaveATitle()
        expectEqual(contents(index), "damaged again")
        expectEqual(try filesSetAside().map(contents), ["damaged"])
    }
}
