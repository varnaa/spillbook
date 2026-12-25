import Cocoa

extension Workspace {
    // Shows every saved choice in the window. Called after any of them changes and when a page opens.
    func apply() {
        applyColours()
        applyTitlePlaceholder()
        applyOrnament()
        applyTypography()
        applySoundSettings()
        styleText()
        renderMarks()
        updateSky()
        resize()
    }

    private func applyColours() {
        let paper = theme.paper
        let ink = theme.ink
        window.backgroundColor = paper
        window.appearance = NSAppearance(named: paper.isDark ? .darkAqua : .aqua)
        header.wantsLayer = true
        header.layer?.backgroundColor = paper.cgColor
        scroll.backgroundColor = paper
        editor.backgroundColor = paper
        editor.textColor = ink
        editor.insertionPointColor = ink
        editor.selectedTextAttributes = [.backgroundColor: ink, .foregroundColor: paper]
        titleField.textColor = ink
        titleEditor.ink = ink
        dividerField.textColor = ink.withAlphaComponent(0.7)
        threadCue.setColours(ink: ink, paper: paper)
    }

    private func applyTitlePlaceholder() {
        let centered = NSMutableParagraphStyle()
        centered.alignment = .center
        titleField.placeholderAttributedString = NSAttributedString(
            string: isOnBack ? "Back of the page" : "Page title",
            attributes: [
                .foregroundColor: theme.ink.withAlphaComponent(0.55),
                .font: NSFont.systemFont(ofSize: 20, weight: .medium), .baselineOffset: -5, .paragraphStyle: centered,
            ])
    }

    // There is room for one motif under the title, so a chapter ornament takes the place of a divider.
    private func applyOrnament() {
        let ornament = chapterOrnaments.first { $0.name == pageStyle(.chapter) }
        let divider = dividers.first { $0.name == pageStyle(.divider) }
        dividerField.stringValue = ornament?.motif ?? divider?.motif ?? ""
        dividerField.isHidden = dividerField.stringValue.isEmpty
        editor.paperTexture = PaperTexture(rawValue: pageStyle(.texture)) ?? .none
    }

    private func applyTypography() {
        let size = CGFloat(prefs.integer(forKey: Setting.textSize))
        let choice = pageStyle(.font)
        let name = choice == "Theme Default" ? theme.font : choice
        bodyFont = pageFont(name, size: size) ?? .monospacedSystemFont(ofSize: size, weight: .regular)
        editor.font = bodyFont

        let isPoetry = pageStyle(.poetry) == "Centered"
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = size * (isPoetry ? 0.65 : 0.4)
        if isPoetry { paragraph.alignment = .center }
        editor.defaultParagraphStyle = paragraph
        editor.textStorage?.addAttribute(
            .paragraphStyle, value: paragraph, range: NSRange(location: 0, length: editor.string.utf16.count))
        editor.typingAttributes = [.font: bodyFont, .foregroundColor: theme.ink, .paragraphStyle: paragraph]
    }

    func applySoundSettings() {
        audio.pack = prefs.string(forKey: Setting.keyboard).flatMap { packs.contains($0) ? $0 : nil } ?? packs[0]
        audio.volume = prefs.float(forKey: Setting.volume) / 100
        audio.isNatural = !prefs.bool(forKey: Setting.originalClicks)
        audio.onlyStops = prefs.bool(forKey: Setting.onlyStops)
        audio.mouseClicks = prefs.bool(forKey: Setting.mouseClicks)
        audio.mouseTone = MouseTone(rawValue: prefs.string(forKey: Setting.mouseTone) ?? "") ?? .classic
        audio.mouseLevel = level(Setting.mouseVolume)
        audio.distinctBackspace = prefs.bool(forKey: Setting.distinctBackspace)
        audio.backspacePack = prefs.string(forKey: Setting.backspaceSound).flatMap { packs.contains($0) ? $0 : nil }
        audio.backspaceLevel = level(Setting.backspaceVolume)
    }

    // These two are saved as they read in the menu, such as "75%".
    private func level(_ setting: String) -> Float {
        (prefs.string(forKey: setting)?.dropLast()).flatMap { Float($0) }.map { $0 / 100 } ?? 1
    }
}
