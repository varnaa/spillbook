import Cocoa

// The looks a page can have of its own. Each is a submenu of the slash menu.
enum PageStyle: String, CaseIterable {
    case divider, planet, font, texture, illumination, poetry, signature, chapter

    var title: String {
        switch self {
        case .divider: return "Title Divider"
        case .planet: return "Planet"
        case .font: return "Font"
        case .texture: return "Paper Texture"
        case .illumination: return "Illuminated Initial"
        case .poetry: return "Poetry"
        case .signature: return "Signature"
        case .chapter: return "Chapter Ornament"
        }
    }

    // The first value is the one a new page has.
    var values: [String] {
        switch self {
        case .divider: return ["None"] + dividers.map(\.name)
        case .planet: return ["Theme Default", "None"] + Planet.allCases.map(\.rawValue)
        case .font: return ["Theme Default"] + pageFonts
        case .texture: return PaperTexture.allCases.map(\.rawValue)
        case .illumination: return ["Standard"] + gems.map(\.name)
        case .poetry: return ["Off", "Centered"]
        case .signature: return ["Off", "Cursive Paragraph"]
        case .chapter: return ["None"] + chapterOrnaments.map(\.name)
        }
    }
}

let dividers = [
    (name: "Fleuron", motif: "── ❦ ──"), (name: "Diamond", motif: "── ◇ ──"), (name: "Floral", motif: "❧ ─ ❧"),
    (name: "Stars", motif: "· ✦ ·"), (name: "Orbit", motif: "─ · ◯ · ─"), (name: "Crescents", motif: "☾ ── ☽"),
]
// U+FE0E keeps the signs of Mars and Venus as text. Without it macOS draws them as emoji.
let chapterOrnaments = [
    (name: "Botanical", motif: "☙  ──  ❦  ──  ❧"), (name: "Celestial", motif: "✧  ·  ☾  ✦  ☽  ·  ✧"),
    (name: "Victorian", motif: "༺  ❦  ༻"), (name: "Planets", motif: "☉  ☽  ♂\u{FE0E}  ☿  ♃  ♀\u{FE0E}  ♄"),
]
let gems = [
    (name: "Gold", rgb: 0xB48830), (name: "Ruby", rgb: 0xB6374A), (name: "Emerald", rgb: 0x0E9F6E),
    (name: "Sapphire", rgb: 0x3F6BF0),
]
let pageFonts = [
    "American Typewriter", "Georgia", "Baskerville", "Courier", "Menlo", "Palatino", "Helvetica Neue",
]

struct StyleChoice {
    let style: PageStyle
    let value: String
}

extension Workspace {
    func pageStyle(_ style: PageStyle) -> String {
        prefs.entry(currentID, in: Setting.pageStyle(style)) ?? style.values[0]
    }

    func setPageStyle(_ style: PageStyle, to value: String) {
        prefs.setEntry(value, currentID, in: Setting.pageStyle(style))
        apply()
    }

    @objc func selectPageStyle(_ item: NSMenuItem) {
        guard let choice = item.representedObject as? StyleChoice else { return }
        if choice.style == .illumination && choice.value != "Standard" && !initialEnabled {
            saveInitialPositions(initialPositions(for: currentID) + [selectedParagraph])
        }
        if choice.style == .signature && choice.value != "Off" {
            prefs.setEntry(selectedParagraph, currentID, in: Setting.signatures)
        }
        setPageStyle(choice.style, to: choice.value)
    }

    func pageFont(_ name: String, size: CGFloat) -> NSFont? {
        NSFont(name: name, size: size) ?? NSFont(name: name.replacingOccurrences(of: " ", with: ""), size: size)
    }
}
