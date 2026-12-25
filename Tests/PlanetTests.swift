import Cocoa

extension Workspace {
    func testPlanets() {
        test("the app starts in a planet theme") {
            prefs.removeObject(forKey: Setting.theme)
            givenPage()
            apply()
            expect(planet == .rahu && !sky.isHidden)
        }

        test("the planet is larger in a larger window") {
            let sky = Sky(frame: NSRect(x: 0, y: 0, width: 1024, height: 700))
            expectEqual(sky.planetSize, 150)
            sky.frame.size = NSSize(width: 1728, height: 1120)
            expectEqual(sky.planetSize, 240)
            sky.frame.size = NSSize(width: 420, height: 320)
            expectEqual(sky.planetSize, 150)
        }

        test("each planet has a theme with its picture and writing that is easy to read") {
            givenPage()
            for planet in Planet.allCases {
                try choose(planet.rawValue, in: barMenu("Themes"))
                expect(self.planet == planet && planet.image != nil && !sky.isHidden, planet.rawValue)
                expect(contrast(theme.ink, theme.paper) >= 7, "\(planet) is hard to read")
                expect(pageFont(theme.font, size: 20) != nil, "\(planet) has no font")
            }
        }

        test("typing moves the planet, unless movement is switched off") {
            givenPage()
            let start = sky.progress
            type("a")
            let isStillByChoice = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            expect(isStillByChoice || sky.progress > start)
            for _ in 0..<600 { sky.advance() }
            expect((0...1).contains(sky.progress), "left the sky")
            try choose("Planets Move as You Type", in: barMenu("View"))
            let still = sky.progress
            type("a")
            expectEqual(sky.progress, still)
            try choose("Planets Move as You Type", in: barMenu("View"))
        }

        test("a page can have no planet, or one that is not from its theme") {
            givenPage()
            try choose("None", in: slashMenu("Planet"))
            expect(planet == nil && sky.isHidden && !editor.isOverSky && scroll.drawsBackground)
            prefs.set(0, forKey: Setting.theme)
            try choose("Shani", in: slashMenu("Planet"))
            expect(planet == .shani && !sky.isHidden)
        }

        test("the planet fades only while words are in front of it") {
            givenPage(String(repeating: "word\n", count: 80))
            setPageStyle(.planet, to: Planet.shani.rawValue)
            expect(!sky.isBehindText, "faded with the page scrolled to its end")
            placeCursor(at: 0)
            apply()
            expect(sky.isBehindText)
            editor.string = "word"
            apply()
            expect(!sky.isBehindText)
        }

        test("the planet fades as the page is scrolled") {
            givenPage(String(repeating: "word\n", count: 80))
            setPageStyle(.planet, to: Planet.shani.rawValue)
            expect(!sky.isBehindText)
            editor.scroll(.zero)
            expect(sky.isBehindText)
        }

        test("the planet stays faded while writing with typewriter scrolling off") {
            prefs.set(false, forKey: Setting.typewriterScrolling)
            givenPage(String(repeating: "word\n", count: 12))
            setPageStyle(.planet, to: Planet.shani.rawValue)
            expect(sky.isBehindText)
            type("a")
            expect(sky.isBehindText)
            prefs.set(true, forKey: Setting.typewriterScrolling)
            apply()
        }
    }

    // The WCAG contrast ratio.
    private func contrast(_ first: NSColor, _ second: NSColor) -> CGFloat {
        let levels = [luminance(first), luminance(second)].sorted()
        return (levels[1] + 0.05) / (levels[0] + 0.05)
    }

    private func luminance(_ colour: NSColor) -> CGFloat {
        func linear(_ part: CGFloat) -> CGFloat {
            part <= 0.03928 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(colour.redComponent) + 0.7152 * linear(colour.greenComponent)
            + 0.0722 * linear(colour.blueComponent)
    }
}
