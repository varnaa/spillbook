import Foundation

// A title index that cannot be read must survive, whatever happens to the titles afterwards.
func testUnreadableTitleIndex() {
    let files = FileManager.default
    let folder = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try! files.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? files.removeItem(at: folder) }
    let index = folder.appendingPathComponent("Page titles.json")
    let date = Date(timeIntervalSince1970: 0)
    func contents(_ url: URL) -> String? { try? String(contentsOf: url, encoding: .utf8) }
    func loadAndSave() {
        let workspace = Workspace(drafts: folder, indexURL: index)
        workspace.loadTitles(at: date)
        workspace.titles["a.md"] = "New title"
        workspace.persistTitles()
    }
    func asideFiles() -> [URL] {
        try! files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("Page titles (unreadable ") }
    }

    try! "damaged".write(to: index, atomically: true, encoding: .utf8)
    loadAndSave()
    precondition(asideFiles().count == 1 && contents(asideFiles()[0]) == "damaged", "Unreadable titles were lost")
    precondition(contents(index) == "{\"a.md\":\"New title\"}")

    // The same moment again, so the name is taken and the move fails.
    try! "damaged again".write(to: index, atomically: true, encoding: .utf8)
    loadAndSave()
    precondition(contents(index) == "damaged again", "Unreadable titles were overwritten")
    precondition(contents(asideFiles()[0]) == "damaged")
    print("PASS unreadable title index is kept")
}
