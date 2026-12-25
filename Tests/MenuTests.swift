import Cocoa

extension Workspace {
    func testMenus() {
        test("every theme and keyboard can be chosen and gets the only tick") {
            for (menu, titles) in [("Themes", themes.map(\.name)), ("Sound", packs)] {
                for title in titles {
                    try choose(title, in: barMenu(menu))
                    let ticked = try titles.filter { try isTicked($0, in: barMenu(menu)) }
                    expectEqual(ticked, [title])
                }
            }
            expectEqual(theme.name, themes.last?.name)
            expectEqual(audio.pack, packs.last)
            prefs.set(0, forKey: Setting.theme)
            apply()
        }

        test("a saved theme that does not exist falls back to the first") {
            prefs.set(999, forKey: Setting.theme)
            expectEqual(theme.name, themes[0].name)
            prefs.set(0, forKey: Setting.theme)
        }

        test("a saved keyboard that is not in the app falls back to the first") {
            prefs.set("Gone", forKey: Setting.keyboard)
            apply()
            expectEqual(audio.pack, packs[0])
        }

        test("a setting turns on and off, with its tick") {
            for (menu, title) in [("View", "Typewriter Scrolling"), ("Sound", "Distinct Backspace")] {
                let before = try isTicked(title, in: barMenu(menu))
                try choose(title, in: barMenu(menu))
                expectEqual(try isTicked(title, in: barMenu(menu)), !before)
                try choose(title, in: barMenu(menu))
                expectEqual(try isTicked(title, in: barMenu(menu)), before)
            }
        }

        test("mouse and backspace choices reach the sound") {
            let sound = try barMenu("Sound")
            try choose("Deep", in: submenu("Mouse Tone", of: sound))
            try choose("25%", in: submenu("Mouse Volume", of: sound))
            try choose("0%", in: submenu("Backspace Volume", of: sound))
            try choose(packs[1], in: submenu("Backspace Sound", of: sound))
            expectEqual(audio.mouseTone, .deep)
            expectEqual(audio.mouseLevel, 0.25)
            expectEqual(audio.backspaceLevel, 0)
            expectEqual(audio.backspacePack, packs[1])
            try choose("Follow Keyboard", in: submenu("Backspace Sound", of: sound))
            expectEqual(audio.backspacePack, nil)
            try choose("Classic", in: submenu("Mouse Tone", of: sound))
            try choose("100%", in: submenu("Mouse Volume", of: sound))
            try choose("100%", in: submenu("Backspace Volume", of: sound))
        }

        test("text size stops at its limits") {
            for _ in 0..<40 { try choose("Larger Text", in: barMenu("View")) }
            expectEqual(bodyFont.pointSize, 48)
            for _ in 0..<40 { try choose("Smaller Text", in: barMenu("View")) }
            expectEqual(bodyFont.pointSize, 12)
            prefs.set(21, forKey: Setting.textSize)
            apply()
        }

        test("no two shortcuts in the menu bar are the same") {
            let shortcuts = app.mainMenu!.items.flatMap { $0.submenu!.items }.filter { !$0.keyEquivalent.isEmpty }
                .map { "\($0.keyEquivalentModifierMask.rawValue) \($0.keyEquivalent)" }
            expectEqual(Set(shortcuts).count, shortcuts.count)
        }
    }
}
