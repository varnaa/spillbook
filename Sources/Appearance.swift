import Cocoa

extension Workspace {
    func apply() {
        let theme = themes[prefs.integer(forKey: "theme")]
        let size = CGFloat(prefs.integer(forKey: "size"))
        let bg = color(theme.1)
        let ink = color(theme.2)
        window.backgroundColor = bg
        header.wantsLayer = true
        header.layer?.backgroundColor = bg.cgColor
        window.appearance = NSAppearance(named: bg.brightnessComponent < 0.5 ? .darkAqua : .aqua)
        titleField.textColor = ink
        titleEditor.ink = ink
        let hint = NSMutableParagraphStyle()
        hint.alignment = .center
        titleField.placeholderAttributedString = NSAttributedString(
            string: "Page title",
            attributes: [
                .foregroundColor: ink.withAlphaComponent(0.55), .font: NSFont.systemFont(ofSize: 20, weight: .medium),
                .baselineOffset: -5, .paragraphStyle: hint,
            ])
        dividerField.textColor = ink.withAlphaComponent(0.7)
        let chapter = pageStyle("chapter", defaultValue: "None")
        let ornaments = ["Botanical": "☙  ──  ❦  ──  ❧", "Celestial": "✧  ·  ☾  ✦  ☽  ·  ✧", "Victorian": "༺  ❦  ༻"]
        dividerField.stringValue = ornaments[chapter] ?? dividers[pageStyle("divider", defaultValue: "None")] ?? ""
        editor.paperTexture = pageStyle("texture", defaultValue: "None")
        editor.needsDisplay = true
        dividerField.isHidden = dividerField.stringValue.isEmpty
        scroll.backgroundColor = bg
        editor.backgroundColor = bg
        editor.textColor = ink
        editor.insertionPointColor = ink
        editor.selectedTextAttributes = [.backgroundColor: ink, .foregroundColor: bg]
        let selectedFont = pageStyle("font", defaultValue: "Theme Default")
        let fontName = selectedFont == "Theme Default" ? theme.3 : selectedFont
        bodyFont = pageFont(fontName, size: size) ?? NSFont.monospacedSystemFont(ofSize: size, weight: .regular)
        editor.font = bodyFont
        let style = NSMutableParagraphStyle()
        style.lineSpacing = size * (pageStyle("poetry", defaultValue: "Off") == "Centered" ? 0.65 : 0.4)
        if pageStyle("poetry", defaultValue: "Off") == "Centered" { style.alignment = .center }
        editor.defaultParagraphStyle = style
        editor.textStorage?.addAttribute(
            .paragraphStyle, value: style, range: NSRange(location: 0, length: editor.textStorage!.length))
        editor.typingAttributes = [.font: bodyFont, .foregroundColor: ink, .paragraphStyle: style]
        if audio.pack != prefs.string(forKey: "pack")! { audio.pack = prefs.string(forKey: "pack")! }
        audio.volume = prefs.float(forKey: "volume") / 100
        audio.mouse = prefs.bool(forKey: "mouse")
        audio.distinctBackspace =
            prefs.object(forKey: "distinctBackspace") == nil ? true : prefs.bool(forKey: "distinctBackspace")
        audio.mouseStyle = prefs.string(forKey: "mouseStyle")!
        audio.backspacePack = prefs.string(forKey: "backspacePack")!
        audio.mouseLevel = Float(prefs.string(forKey: "mouseLevel")!.dropLast())! / 100
        audio.backspaceLevel = Float(prefs.string(forKey: "backspaceLevel")!.dropLast())! / 100
        refreshMenuChecks()
        updateInitial()
        renderMarks()
        resize()
    }

    private func refreshMenuChecks() {
        for item in choices {
            // Items that carry a preference key are one value of a submenu.
            if let key = item.representedObject as? String {
                item.state = prefs.string(forKey: key) == item.title ? .on : .off
            } else {
                item.state = isChosen(item.title) ? .on : .off
            }
        }
    }

    private func isChosen(_ title: String) -> Bool {
        switch title {
        case "Mouse Clicks": return audio.mouse
        case "Distinct Backspace": return audio.distinctBackspace
        case "Vintage Initial": return initialEnabled
        case "Auto-capitalize First Letter": return prefs.bool(forKey: "autoCapitalize")
        case "Typewriter Scrolling": return prefs.bool(forKey: "center")
        default:
            return title == themes[prefs.integer(forKey: "theme")].0 || title == audio.pack
                || title == "\(prefs.integer(forKey: "volume"))%"
        }
    }
}
