import Foundation

// The names settings are saved under. Changing one would lose what a writer has already chosen.
enum Setting {
    static let theme = "theme"
    static let textSize = "size"
    static let typewriterScrolling = "center"
    static let autoCapitalize = "autoCapitalize"
    static let planetsMove = "planetsMove"

    static let keyboard = "pack"
    static let volume = "volume"
    static let originalClicks = "originalClicks"
    static let onlyStops = "onlyStops"
    static let mouseClicks = "mouse"
    static let mouseTone = "mouseStyle"
    static let mouseVolume = "mouseLevel"
    static let distinctBackspace = "distinctBackspace"
    static let backspaceSound = "backspacePack"
    static let backspaceVolume = "backspaceLevel"

    static let openPage = "draft"
    static let initials = "paragraphInitials"
    static let pageWideInitials = "pageInitials"
    static let signatures = "signaturePositions"
    static let pockets = "pockets"
    static let threads = "threads"
    static let colourMeanings = "inkMeanings"

    static func pageStyle(_ style: PageStyle) -> String { "pageStyle-" + style.rawValue }
    static func marks(onPage id: String) -> String { "marks." + id }

    static func registerDefaults() {
        prefs.register(defaults: [
            theme: themes.firstIndex { $0.planet == .rahu } ?? 0, textSize: 21, typewriterScrolling: true,
            autoCapitalize: false, planetsMove: true,
            keyboard: packs[0], volume: 50, mouseClicks: true, mouseTone: "Classic", mouseVolume: "100%",
            distinctBackspace: true, backspaceSound: "Follow Keyboard", backspaceVolume: "100%",
        ])
    }
}

// Settings with one value for each page are saved as a dictionary with the page's id as the key.
extension UserDefaults {
    func entry<Value>(_ name: String, in key: String) -> Value? {
        dictionary(forKey: key)?[name] as? Value
    }

    func setEntry(_ value: Any?, _ name: String, in key: String) {
        var entries = dictionary(forKey: key) ?? [:]
        entries[name] = value
        set(entries, forKey: key)
    }

    func toggle(_ key: String) { set(!bool(forKey: key), forKey: key) }
}
