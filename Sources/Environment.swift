import Cocoa

// A separate folder for writing and settings, used to try the app without touching real pages.
let dataDirectory = ProcessInfo.processInfo.environment["SPILLBOOK_DATA_DIR"].map { URL(fileURLWithPath: $0) }

// A variable so that the tests can swap in a throwaway store before anything reads it.
var prefs: UserDefaults =
    dataDirectory.map { UserDefaults(suiteName: $0.appendingPathComponent("prefs").path)! }
    ?? .standard

let app = NSApplication.shared

let applicationSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
