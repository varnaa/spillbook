import Cocoa

let dividers = ["None": "", "Fleuron": "── ❦ ──", "Diamond": "── ◇ ──", "Floral": "❧ ─ ❧", "Stars": "· ✦ ·"]
let fontNames = [
    "Theme Default", "American Typewriter", "Georgia", "Baskerville", "Courier", "Menlo", "Palatino", "Helvetica Neue",
]

extension Workspace {
    func pageStyle(_ key: String, defaultValue: String) -> String {
        (prefs.dictionary(forKey: "pageStyle-" + key) as? [String: String])?[currentID] ?? defaultValue
    }

    func setPageStyle(_ key: String, value: String) {
        var settings = prefs.dictionary(forKey: "pageStyle-" + key) as? [String: String] ?? [:]
        settings[currentID] = value
        prefs.set(settings, forKey: "pageStyle-" + key)
        apply()
    }

    func appendStyleMenus(to menu: NSMenu) {
        addInkMenu(menu)
        let room = NSMenu(title: "Writing Room")
        menu.addItem(withTitle: "Writing Room", action: nil, keyEquivalent: "").submenu = room
        for name in ["Scene Roulette", "Echoes", "Rhythm", "Time Capsule", "Read Aloud / Stop"] {
            let item = room.addItem(withTitle: name, action: #selector(writingTool(_:)), keyEquivalent: "")
            item.target = self
        }
        for (label, key, values, fallback) in [
            ("Title Divider", "divider", ["None", "Fleuron", "Diamond", "Floral", "Stars"], "None"),
            ("Font", "font", fontNames, "Theme Default"),
            ("Paper Texture", "texture", ["None", "Parchment", "Aged Ivory", "Linen", "Faded Stationery"], "None"),
            ("Illuminated Initial", "illumination", ["Standard", "Gold", "Ruby"], "Standard"),
            ("Poetry", "poetry", ["Off", "Centered"], "Off"),
            ("Signature", "signature", ["Off", "Cursive Paragraph"], "Off"),
            ("Chapter Ornament", "chapter", ["None", "Botanical", "Celestial", "Victorian"], "None"),
        ] {
            let submenu = NSMenu(title: label)
            menu.addItem(withTitle: label, action: nil, keyEquivalent: "").submenu = submenu
            for value in values {
                let item = submenu.addItem(withTitle: value, action: #selector(selectPageStyle(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = [key, value]
                if key == "font", let font = pageFont(value, size: 15) {
                    item.attributedTitle = NSAttributedString(string: value, attributes: [.font: font])
                } else if key == "divider", let motif = dividers[value], !motif.isEmpty {
                    item.title = value + "    " + motif
                }
                item.state = pageStyle(key, defaultValue: fallback) == value ? .on : .off
            }
        }
    }

    @objc func selectPageStyle(_ item: NSMenuItem) {
        guard let pair = item.representedObject as? [String], pair.count == 2 else { return }
        if pair[0] == "illumination" && pair[1] != "Standard" && !initialEnabled {
            var positions = initialPositions(for: currentID)
            positions.append(selectedParagraph)
            saveInitialPositions(positions)
        }
        if pair[0] == "signature" && pair[1] == "Cursive Paragraph" {
            var positions = prefs.dictionary(forKey: "signaturePositions") as? [String: Int] ?? [:]
            positions[currentID] = selectedParagraph
            prefs.set(positions, forKey: "signaturePositions")
        }
        setPageStyle(pair[0], value: pair[1])
    }

    func pageFont(_ name: String, size: CGFloat) -> NSFont? {
        NSFont(name: name, size: size) ?? NSFont(name: name.replacingOccurrences(of: " ", with: ""), size: size)
    }
}
