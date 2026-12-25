import Cocoa

extension Workspace {
    func testEditor() {
        test("only the first letter of a page is made a capital, and only when asked") {
            givenPage()
            editor.keyDown(with: keyDown("a"))
            expectEqual(editor.string, "a")
            prefs.set(true, forKey: Setting.autoCapitalize)
            givenPage()
            editor.keyDown(with: keyDown("a"))
            editor.keyDown(with: keyDown("a"))
            expectEqual(editor.string, "Aa")
            prefs.set(false, forKey: Setting.autoCapitalize)
        }

        test("a slash opens the menu only at the start of a line") {
            var opened = 0
            let makeMenu = editor.makeSlashMenu
            editor.makeSlashMenu = {
                opened += 1
                return nil
            }
            defer { editor.makeSlashMenu = makeMenu }
            givenPage("a")
            editor.keyDown(with: keyDown("/"))
            expectEqual(opened, 0)
            expectEqual(editor.string, "a/")
            type("\n")
            editor.keyDown(with: keyDown("/"))
            expectEqual(opened, 1)
            expectEqual(editor.string, "a/\n")
        }

        test("a pull quote is ready to be typed over") {
            givenPage()
            try choose("Typewriter Pull Quote", in: makeSlashMenu())
            type("My words")
            expectEqual(editor.string, "❝  My words  ❞\n")
        }

        test("spelling is corrected without red lines") {
            expect(editor.isAutomaticSpellingCorrectionEnabled && !editor.isContinuousSpellCheckingEnabled)
        }

        test("a click at the left edge of any line lands before its first letter") {
            givenPage(String(repeating: "Rain fell on the harbour. ", count: 25))
            let layout = editor.layoutManager!
            layout.ensureLayout(for: editor.textContainer!)
            var lines = 0
            layout.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: layout.numberOfGlyphs)) {
                _, used, _, line, _ in
                let origin = self.editor.textContainerOrigin
                let edge = NSPoint(x: origin.x + used.minX, y: origin.y + used.midY)
                expectEqual(self.editor.lineStart(at: edge), layout.characterIndexForGlyph(at: line.location))
                lines += 1
            }
            expect(lines > 2, "the text did not wrap")
        }
    }
}
