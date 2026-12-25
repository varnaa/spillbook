import Foundation

// The first sound is the default. Packs added later follow the original four in name order.
let packs: [String] = {
    let original = ["Office Keyboard", "Typewriter", "Terminal", "Laptop Keys"]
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
