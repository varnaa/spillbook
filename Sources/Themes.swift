import Cocoa

struct Theme {
    let name: String
    let paper: NSColor
    let ink: NSColor
    let font: String
    let planet: Planet?

    init(_ name: String, paper: Int, ink: Int, font: String, planet: Planet? = nil) {
        self.name = name
        self.paper = NSColor(rgb: paper)
        self.ink = NSColor(rgb: ink)
        self.font = font
        self.planet = planet
    }

    init(_ planet: Planet, paper: Int, ink: Int, font: String) {
        self.init(planet.rawValue, paper: paper, ink: ink, font: font, planet: planet)
    }
}

// In menu order. The saved choice is a place in this list, so new themes go at the end.
let themes = [
    Theme("Green Terminal", paper: 0x000000, ink: 0x82F598, font: "Menlo"),
    Theme("Amber Terminal", paper: 0x000000, ink: 0xFFBC54, font: "Monaco"),
    Theme("Moonlight", paper: 0x0D1520, ink: 0xCEE7FD, font: "Menlo"),
    Theme("Ivory Paper", paper: 0xFFF9EB, ink: 0x302C26, font: "Georgia"),
    Theme("Vintage Ribbon", paper: 0xE8D5AF, ink: 0x432E21, font: "American Typewriter"),
    Theme("Blue Carbon", paper: 0xE6EEF1, ink: 0x18385C, font: "Courier"),
    Theme("Rose Letter", paper: 0xF7E6E0, ink: 0x502F38, font: "Baskerville"),
    Theme("Midnight Press", paper: 0x211B18, ink: 0xF5DDB7, font: "American Typewriter"),
    Theme(.surya, paper: 0x4A0713, ink: 0xFFD27A, font: "Baskerville"),
    Theme(.chandra, paper: 0x141B33, ink: 0xEEF1FA, font: "Palatino"),
    Theme(.mangala, paper: 0x5A160A, ink: 0xFFD0B0, font: "American Typewriter"),
    Theme(.budha, paper: 0x04362C, ink: 0xB9F7CF, font: "Menlo"),
    Theme(.guru, paper: 0x5A3300, ink: 0xFFDF5E, font: "Georgia"),
    Theme(.shukra, paper: 0x4A0A44, ink: 0xFFD3F1, font: "Baskerville"),
    Theme(.shani, paper: 0x0B1A66, ink: 0xD3DFFF, font: "Courier"),
    Theme(.rahu, paper: 0x26104A, ink: 0xFFB95C, font: "Monaco"),
    Theme(.ketu, paper: 0x2F4208, ink: 0xF6EE8E, font: "American Typewriter"),
]

extension Workspace {
    var theme: Theme {
        let choice = prefs.integer(forKey: Setting.theme)
        return themes.indices.contains(choice) ? themes[choice] : themes[0]
    }
}

extension NSColor {
    convenience init(rgb: Int) {
        self.init(
            srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255, blue: CGFloat(rgb & 255) / 255,
            alpha: 1)
    }

    var isDark: Bool { brightnessComponent < 0.5 }
}
