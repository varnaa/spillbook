import Cocoa

// The nine planets, in the order of the days of the week with the two lunar nodes last.
// Each one is also a theme of its own.
enum Planet: String, CaseIterable {
    case surya = "Surya (Sun)"
    case chandra = "Chandra (Moon)"
    case mangala = "Mangala (Mars)"
    case budha = "Budha (Mercury)"
    case guru = "Guru (Jupiter)"
    case shukra = "Shukra (Venus)"
    case shani = "Shani (Saturn)"
    case rahu = "Rahu (North Node)"
    case ketu = "Ketu (South Node)"

    private static let images: [Planet: NSImage] = {
        let folder = Bundle.main.resourceURL!.appendingPathComponent("Planets")
        return Dictionary(
            uniqueKeysWithValues: allCases.compactMap { planet in
                NSImage(contentsOf: folder.appendingPathComponent("\(planet).png")).map { (planet, $0) }
            })
    }()

    var image: NSImage? { Self.images[self] }

    var icon: NSImage? {
        let icon = image?.copy() as? NSImage
        icon?.size = NSSize(width: 20, height: 20)
        return icon
    }
}

extension Workspace {
    // A page can choose its own planet or none. Otherwise it shows the planet of a planet theme.
    var planet: Planet? {
        let choice = pageStyle(.planet)
        return choice == "Theme Default" ? theme.planet : Planet(rawValue: choice)
    }

    func updateSky() {
        sky.show(planet, ink: theme.ink)
        sky.moves =
            prefs.bool(forKey: Setting.planetsMove) && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        scroll.drawsBackground = planet == nil
        editor.isOverSky = planet != nil
        dimSkyBehindText()
    }

    // The planet stays below the writing. When the words reach that far down it fades, so they stay easy to read.
    @objc func dimSkyBehindText() {
        guard planet != nil, let layout = editor.layoutManager, let container = editor.textContainer else { return }
        layout.ensureLayout(for: container)
        let end = editor.textContainerOrigin.y + layout.usedRect(for: container).maxY
        let visibleEnd = editor.convert(NSPoint(x: 0, y: end), to: sky).y
        sky.isBehindText = !editor.string.isEmpty && visibleEnd < sky.top
    }
}
