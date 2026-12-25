import Cocoa

extension Workspace {
    func buildMenus() {
        let bar = NSMenu()
        button(addMenu("Spillbook", to: bar), "Quit Spillbook", "q", #selector(NSApplication.terminate(_:)))
        buildJournalMenu(addMenu("Journal", to: bar))
        buildEditMenu(addMenu("Edit", to: bar))
        buildViewMenu(addMenu("View", to: bar))
        let themeMenu = addMenu("Themes", to: bar)
        for (index, theme) in themes.enumerated() {
            button(themeMenu, theme.0, String(index + 1))
        }
        buildSoundMenu(addMenu("Sound", to: bar))
        app.mainMenu = bar
    }

    private func addMenu(_ title: String, to bar: NSMenu) -> NSMenu {
        let item = bar.addItem(withTitle: title, action: nil, keyEquivalent: "")
        let menu = NSMenu(title: title)
        item.submenu = menu
        return menu
    }

    // Items without an action of their own are handled by command(_:), which also keeps their tick.
    private func button(
        _ menu: NSMenu, _ title: String, _ key: String = "",
        _ action: Selector = #selector(command(_:))
    ) {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
        if action == #selector(command(_:)) {
            item.target = self
            choices.append(item)
        }
    }

    private func buildJournalMenu(_ menu: NSMenu) {
        button(menu, "New Page", "n")
        button(menu, "Import Page…", "o")
        button(menu, "Save", "s")
        button(menu, "Export Page…", "S")
        button(menu, "Close", "w", #selector(NSWindow.performClose(_:)))
    }

    private func buildEditMenu(_ menu: NSMenu) {
        let commands = [
            ("Undo", "z", "undo:"), ("Redo", "Z", "redo:"), ("Cut", "x", "cut:"),
            ("Copy", "c", "copy:"), ("Paste", "v", "paste:"), ("Select All", "a", "selectAll:"),
        ]
        for (title, key, action) in commands {
            button(menu, title, key, NSSelectorFromString(action))
        }
    }

    private func buildViewMenu(_ menu: NSMenu) {
        button(menu, "Full Screen", "f", #selector(NSWindow.toggleFullScreen(_:)))
        menu.items.last!.keyEquivalentModifierMask = [.command, .control]
        button(menu, "Typewriter Scrolling", "t")
        button(menu, "Vintage Initial")
        button(menu, "Auto-capitalize First Letter")
        button(menu, "Larger Text", "=")
        button(menu, "Smaller Text", "-")
    }

    private func buildSoundMenu(_ menu: NSMenu) {
        for pack in packs {
            button(menu, pack)
        }
        menu.addItem(.separator())
        button(menu, "Mouse Clicks")
        button(menu, "Distinct Backspace")
        let levels = ["100%", "75%", "50%", "25%", "0%"]
        addChoices("Mouse Tone", key: "mouseStyle", values: ["Classic", "Soft", "Deep"], to: menu)
        addChoices("Backspace Sound", key: "backspacePack", values: ["Follow Keyboard"] + packs, to: menu)
        addChoices("Mouse Volume", key: "mouseLevel", values: levels, to: menu)
        addChoices("Backspace Volume", key: "backspaceLevel", values: levels, to: menu)
        button(menu, "Preview Sound")
        menu.addItem(.separator())
        for volume in [0, 25, 50, 75, 100] {
            button(menu, "\(volume)%")
        }
    }

    // A submenu for one preference; the first value is its default.
    private func addChoices(_ title: String, key: String, values: [String], to menu: NSMenu) {
        prefs.register(defaults: [key: values[0]])
        let submenu = NSMenu(title: title)
        menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = submenu
        for value in values {
            button(submenu, value)
            submenu.items.last?.representedObject = key
        }
    }

    @objc func command(_ item: NSMenuItem) {
        let title = item.title
        if let key = item.representedObject as? String {
            prefs.set(title, forKey: key)
            apply()
            audio.preview()
            return
        }
        switch title {
        case "New Page":
            newPage()
            return
        case "Import Page…":
            let panel = NSOpenPanel()
            guard panel.runModal() == .OK, let url = panel.url else { return }
            do { try replace(String(contentsOf: url, encoding: .utf8), url: url) } catch {
                NSAlert(error: error).runModal()
            }
            return
        case "Save":
            backup()
            return
        case "Export Page…":
            exportPage()
            return

        case "Preview Sound":
            audio.preview()
            return
        case "Distinct Backspace": prefs.set(!audio.distinctBackspace, forKey: "distinctBackspace")
        case "Mouse Clicks": prefs.set(!audio.mouse, forKey: "mouse")
        case "Vintage Initial":
            toggleInitial()
            return
        case "Auto-capitalize First Letter": prefs.set(!prefs.bool(forKey: "autoCapitalize"), forKey: "autoCapitalize")
        case "Typewriter Scrolling": prefs.set(!prefs.bool(forKey: "center"), forKey: "center")
        case "Larger Text", "Smaller Text":
            prefs.set(
                min(48, max(12, prefs.integer(forKey: "size") + (title == "Larger Text" ? 2 : -2))), forKey: "size")
        default:
            if let i = themes.firstIndex(where: { $0.0 == title }) {
                prefs.set(i, forKey: "theme")
            } else if packs.contains(title) {
                prefs.set(title, forKey: "pack")
            } else if let v = Int(title.dropLast()) {
                prefs.set(v, forKey: "volume")
            }
        }
        apply()
    }
}
