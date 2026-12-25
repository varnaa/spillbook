import Cocoa

// The menu that opens when a line starts with a slash, or with Command and slash anywhere.
extension Workspace {
    private static let quote = "❝  Quote  ❞\n"
    private static let blocks = [
        ("Typewriter Pull Quote", quote),
        ("Vintage Rule", "────────────────────\n"),
        ("Ornamental Rule", "────── ✦ ──────\n"),
        ("Floral Rule", "❧ ─────────── ❧\n"),
        ("Double Rule", "════════════════════\n"),
        ("Moon Phases Rule", "●  ◐  ○  ◑  ●\n"),
        ("Orbit Rule", "──── · ◯ · ────\n"),
        ("Literal Slash", "/"),
    ]

    func makeSlashMenu() -> NSMenu {
        let menu = NSMenu()
        for (title, block) in Self.blocks {
            menu.add(title, #selector(insertBlock(_:)), to: self, holding: block)
        }
        menu.add(initialEnabled ? "Remove Vintage Initial" : "Add Vintage Initial", #selector(toggleInitial), to: self)
        fillHighlighterMenu(menu.addSubmenu("Highlighter"))
        fillReadOneColourMenu(menu.addSubmenu("Read One Colour"))
        fillPocketMenu(menu.addSubmenu("Pocket"))
        fillTypingFeelMenu(menu.addSubmenu("Typing Feel"))
        fillWritingRoomMenu(menu.addSubmenu("Writing Room"))
        for style in PageStyle.allCases { fillStyleMenu(menu.addSubmenu(style.title), style) }
        return menu
    }

    @objc func insertBlock(_ item: NSMenuItem) {
        guard let block = item.representedObject as? String else { return }
        let start = editor.selectedRange().location
        editor.insertText(block, replacementRange: editor.selectedRange())
        if block == Self.quote {
            let placeholder = (block as NSString).range(of: "Quote")
            editor.setSelectedRange(NSRange(location: start + placeholder.location, length: placeholder.length))
        }
        window.makeFirstResponder(editor)
    }

    private func fillHighlighterMenu(_ menu: NSMenu) {
        for colour in highlightColours {
            let item = menu.add(colourTitle(colour), #selector(highlight(_:)), to: self, holding: colour)
            item.image = colour.swatch
        }
        menu.add("Remove Highlight", #selector(removeHighlight), to: self)
    }

    private func fillReadOneColourMenu(_ menu: NSMenu) {
        for colour in highlightColours {
            let item = menu.add(colourTitle(colour), #selector(readColour(_:)), to: self, holding: colour)
            item.image = colour.swatch
        }
        menu.addItem(.separator())
        menu.add("Name the Colours…", #selector(nameColours), to: self)
    }

    private func fillPocketMenu(_ menu: NSMenu) {
        menu.add("Tuck a Thought Away…", #selector(pocketThought), to: self)
        guard !pocket.isEmpty else { return }
        menu.addItem(.separator())
        for thought in pocket {
            let title = thought.count > 60 ? thought.prefix(60) + "…" : thought
            let item = menu.add(title, #selector(takeFromPocket(_:)), to: self, holding: thought)
            item.toolTip = "Move this onto the page"
        }
    }

    private func fillTypingFeelMenu(_ menu: NSMenu) {
        for (title, isOriginal) in [("Natural", false), ("Original", true)] {
            let item = menu.add(title, #selector(selectTypingFeel(_:)), to: self, holding: isOriginal)
            item.state = prefs.bool(forKey: Setting.originalClicks) == isOriginal ? .on : .off
        }
    }

    @objc private func selectTypingFeel(_ item: NSMenuItem) {
        prefs.set(item.representedObject, forKey: Setting.originalClicks)
        applySoundSettings()
    }

    private func fillWritingRoomMenu(_ menu: NSMenu) {
        menu.add("Scene Roulette", #selector(showScenePrompt), to: self)
        menu.add("Echoes", #selector(showEchoes), to: self)
        menu.add("Rhythm", #selector(showRhythm), to: self)
        menu.add("Time Capsule", #selector(insertTimeCapsule), to: self)
        menu.add("Read Aloud / Stop", #selector(readAloudOrStop), to: self)
    }

    private func fillStyleMenu(_ menu: NSMenu, _ style: PageStyle) {
        for value in style.values {
            let choice = StyleChoice(style: style, value: value)
            let item = menu.add(value, #selector(selectPageStyle(_:)), to: self, holding: choice)
            item.state = pageStyle(style) == value ? .on : .off
            switch style {
            case .divider:
                if let divider = dividers.first(where: { $0.name == value }) { item.title += "    " + divider.motif }
            case .planet: item.image = Planet(rawValue: value)?.icon
            case .font:
                if let font = pageFont(value, size: 15) {
                    item.attributedTitle = NSAttributedString(string: value, attributes: [.font: font])
                }
            default: break
            }
        }
    }
}

extension NSMenu {
    @discardableResult func add(
        _ title: String, _ action: Selector, to target: AnyObject?, key: String = "", holding object: Any? = nil
    ) -> NSMenuItem {
        let item = addItem(withTitle: title, action: action, keyEquivalent: key)
        item.target = target
        item.representedObject = object
        return item
    }

    func addSubmenu(_ title: String) -> NSMenu {
        let menu = NSMenu(title: title)
        addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = menu
        return menu
    }
}
