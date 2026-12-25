import Foundation

// The four original sounds keep their places; packs added later follow in name order.
let packs: [String] = {
    let original = ["Typewriter", "Terminal", "Office Keyboard", "Laptop Keys"]
    let root = Bundle.main.resourceURL!.appendingPathComponent("Sounds")
    let folders = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
    let added =
        folders
        .filter { FileManager.default.fileExists(atPath: $0.appendingPathComponent("config.json").path) }
        .map { $0.lastPathComponent }
        .filter { $0 != "Mouse" && !original.contains($0) }
        .sorted()
    return original + added
}()
