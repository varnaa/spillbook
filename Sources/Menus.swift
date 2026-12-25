import Cocoa

// One value of a saved setting. Its menu item has a tick while that value is the chosen one.
struct SettingChoice {
    let key: String
    let value: NSObject

    var isChosen: Bool { prefs.object(forKey: key) as? NSObject == value }
}

// The menu bar.
extension Workspace: NSMenuItemValidation {
    func buildMenuBar() {
        let bar = NSMenu()
        bar.addSubmenu("Spillbook").add(
            "Quit Spillbook", #selector(NSApplication.terminate(_:)), to: nil, key: "q")
        fillJournalMenu(bar.addSubmenu("Journal"))
        fillEditMenu(bar.addSubmenu("Edit"))
        fillViewMenu(bar.addSubmenu("View"))
        fillThemesMenu(bar.addSubmenu("Themes"))
        fillSoundMenu(bar.addSubmenu("Sound"))
        app.mainMenu = bar
    }

    // AppKit asks this for each item just before its menu opens.
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if let choice = item.representedObject as? SettingChoice { item.state = choice.isChosen ? .on : .off }
        switch item.action {
        case #selector(toggleSetting(_:)): item.state = isOn(item) ? .on : .off
        // The slash menu says Add or Remove instead of showing a tick.
        case #selector(toggleInitial) where item.menu?.supermenu === app.mainMenu:
            item.state = initialEnabled ? .on : .off
        case #selector(turnPageOver): item.state = isOnBack ? .on : .off
        case #selector(liftToFront): return isOnBack
        default: break
        }
        return true
    }

    private func fillJournalMenu(_ menu: NSMenu) {
        menu.add("New Page", #selector(newPage), to: self, key: "n")
        menu.add("Import Page…", #selector(importPage), to: self, key: "o")
        menu.add("Save", #selector(savePage), to: self, key: "s")
        menu.add("Export Page…", #selector(exportPage), to: self, key: "S")
        menu.addItem(.separator())
        menu.add("Tuck a Thought Away…", #selector(pocketThought), to: self, key: "P")
        menu.add("Leave a Thread…", #selector(leaveThread), to: self, key: "T")
        menu.add("Turn the Page Over", #selector(turnPageOver), to: self, key: "B")
        menu.add("Lift to the Front", #selector(liftToFront), to: self, key: "L")
        menu.addItem(.separator())
        menu.add("Close", #selector(NSWindow.performClose(_:)), to: nil, key: "w")
    }

    private func fillEditMenu(_ menu: NSMenu) {
        menu.add("Undo", Selector(("undo:")), to: nil, key: "z")
        menu.add("Redo", Selector(("redo:")), to: nil, key: "Z")
        menu.add("Cut", #selector(NSText.cut(_:)), to: nil, key: "x")
        menu.add("Copy", #selector(NSText.copy(_:)), to: nil, key: "c")
        menu.add("Paste", #selector(NSText.paste(_:)), to: nil, key: "v")
        menu.add("Select All", #selector(NSText.selectAll(_:)), to: nil, key: "a")
    }

    private func fillViewMenu(_ menu: NSMenu) {
        menu.add("Full Screen", #selector(NSWindow.toggleFullScreen(_:)), to: nil, key: "f")
            .keyEquivalentModifierMask = [.command, .control]
        addToggle("Typewriter Scrolling", Setting.typewriterScrolling, to: menu, key: "t")
        menu.add("Vintage Initial", #selector(toggleInitial), to: self)
        addToggle("Auto-capitalize First Letter", Setting.autoCapitalize, to: menu)
        addToggle("Planets Move as You Type", Setting.planetsMove, to: menu)
        menu.add("Larger Text", #selector(enlargeText), to: self, key: "=")
        menu.add("Smaller Text", #selector(shrinkText), to: self, key: "-")
    }

    // The first themes have Command and a number. The planets have Option as well.
    private func fillThemesMenu(_ menu: NSMenu) {
        let planetsStart = themes.firstIndex { $0.planet != nil } ?? themes.count
        for (index, theme) in themes.enumerated() {
            if index == planetsStart { menu.addItem(.separator()) }
            let isPlanet = index >= planetsStart
            let number = isPlanet ? index - planetsStart + 1 : index + 1
            let item = addChoice(theme.name, Setting.theme, index as NSNumber, to: menu, key: String(number))
            item.keyEquivalentModifierMask = isPlanet ? [.command, .option] : [.command]
        }
    }

    private func fillSoundMenu(_ menu: NSMenu) {
        for pack in packs { addChoice(pack, Setting.keyboard, pack as NSString, to: menu) }
        menu.addItem(.separator())
        addToggle("Only Full Stops and Return", Setting.onlyStops, to: menu)
        addToggle("Mouse Clicks", Setting.mouseClicks, to: menu)
        addToggle("Distinct Backspace", Setting.distinctBackspace, to: menu)
        let levels = ["100%", "75%", "50%", "25%", "0%"]
        addSoundChoices("Mouse Tone", Setting.mouseTone, MouseTone.allCases.map(\.rawValue), to: menu)
        addSoundChoices("Backspace Sound", Setting.backspaceSound, ["Follow Keyboard"] + packs, to: menu)
        addSoundChoices("Mouse Volume", Setting.mouseVolume, levels, to: menu)
        addSoundChoices("Backspace Volume", Setting.backspaceVolume, levels, to: menu)
        menu.add("Preview Sound", #selector(previewSound), to: self)
        menu.addItem(.separator())
        for volume in [0, 25, 50, 75, 100] { addChoice("\(volume)%", Setting.volume, volume as NSNumber, to: menu) }
    }

    // MARK: Items for settings

    private func addToggle(_ title: String, _ setting: String, to menu: NSMenu, key: String = "") {
        menu.add(title, #selector(toggleSetting(_:)), to: self, key: key, holding: setting)
    }

    @discardableResult private func addChoice(
        _ title: String, _ setting: String, _ value: NSObject, to menu: NSMenu, key: String = ""
    ) -> NSMenuItem {
        let choice = SettingChoice(key: setting, value: value)
        return menu.add(title, #selector(chooseSetting(_:)), to: self, key: key, holding: choice)
    }

    // These are heard straight away, so the choice can be made by ear.
    private func addSoundChoices(_ title: String, _ setting: String, _ values: [String], to menu: NSMenu) {
        let submenu = menu.addSubmenu(title)
        for value in values {
            addChoice(value, setting, value as NSString, to: submenu).action = #selector(chooseAndPreviewSetting(_:))
        }
    }

    private func isOn(_ item: NSMenuItem) -> Bool {
        (item.representedObject as? String).map(prefs.bool(forKey:)) ?? false
    }

    @objc func toggleSetting(_ item: NSMenuItem) {
        guard let setting = item.representedObject as? String else { return }
        prefs.toggle(setting)
        apply()
    }

    @objc func chooseSetting(_ item: NSMenuItem) {
        guard let choice = item.representedObject as? SettingChoice else { return }
        prefs.set(choice.value, forKey: choice.key)
        apply()
    }

    @objc func chooseAndPreviewSetting(_ item: NSMenuItem) {
        chooseSetting(item)
        previewSound()
    }

    @objc func previewSound() { audio.preview() }

    @objc func enlargeText() { changeTextSize(by: 2) }

    @objc func shrinkText() { changeTextSize(by: -2) }

    private func changeTextSize(by points: Int) {
        prefs.set(min(48, max(12, prefs.integer(forKey: Setting.textSize) + points)), forKey: Setting.textSize)
        apply()
    }
}
