import Cocoa

extension Workspace {
    // Drawing a window this large uses the graphics chip, which a small or unshown window never does.
    // The window is see-through and far from every display, so nothing appears on screen.
    func testFullScreen() {
        test("every theme is drawn at the size of a full screen and back") {
            let style = window.styleMask
            let small = NSRect(x: -20000, y: -20000, width: 1024, height: 700)
            let full = NSRect(x: -20000, y: -20000, width: 1728, height: 1117)
            window.alphaValue = 0
            window.styleMask = [.borderless, .resizable]
            window.setFrame(small, display: true)
            window.orderBack(nil)
            givenPage("Some words.")
            for index in themes.indices {
                prefs.set(index, forKey: Setting.theme)
                apply()
                window.setFrame(full, display: true)
                RunLoop.main.run(until: Date().addingTimeInterval(0.2))
                expectEqual(scroll.frame.width, full.width, themes[index].name)
                window.setFrame(small, display: true)
                RunLoop.main.run(until: Date().addingTimeInterval(0.1))
            }
            window.orderOut(nil)
            window.styleMask = style
            window.alphaValue = 1
        }
    }
}
