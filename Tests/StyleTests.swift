import Cocoa

extension Workspace {
    func testStyles() {
        test("every font in the menu is on this Mac") {
            for name in pageFonts { expect(pageFont(name, size: 15) != nil, name) }
        }

        test("a page keeps its own look") {
            let styled = givenPage()
            try choose("Diamond", in: slashMenu("Title Divider"))
            try choose("Georgia", in: slashMenu("Font"))
            try choose("Linen", in: slashMenu("Paper Texture"))
            givenPage()
            expectEqual(dividerField.stringValue, "")
            expectEqual(editor.paperTexture, .none)
            openPage(styled)
            expectEqual(dividerField.stringValue, "── ◇ ──")
            expect(bodyFont.fontName.contains("Georgia"))
            expectEqual(editor.paperTexture, .linen)
        }

        test("a chapter ornament takes the place of a divider") {
            givenPage()
            setPageStyle(.divider, to: "Diamond")
            setPageStyle(.chapter, to: "Celestial")
            expect(dividerField.stringValue.contains("☾"))
        }

        test("poetry is centered") {
            givenPage("At dusk")
            setPageStyle(.poetry, to: "Centered")
            let style = editor.textStorage!.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle
            expectEqual(style?.alignment, .center)
        }

        test("a big first letter changes the look and not the words") {
            let page = givenPage("Aa")
            toggleInitial()
            expect(font(at: 0).pointSize > font(at: 1).pointSize)
            expectEqual(editor.string, "Aa")
            givenPage()
            expect(!initialEnabled)
            openPage(page)
            expect(initialEnabled && font(at: 0).pointSize > font(at: 1).pointSize)
            toggleInitial()
            expect(!initialEnabled && font(at: 0) == font(at: 1))
        }

        test("big first letters stay with their paragraphs") {
            let page = givenPage("First\nSecond\nThird")
            for position in [0, 6] {
                placeCursor(at: position)
                toggleInitial()
            }
            placeCursor(at: 0)
            type("New\n")
            expectEqual(initialPositions(for: page), [4, 10])
            placeCursor(at: 10)
            toggleInitial()
            expectEqual(initialPositions(for: page), [4])
        }

        test("a big first letter can wait on an empty last line") {
            let page = givenPage("First\n")
            toggleInitial()
            expectEqual(initialPositions(for: page), [6])
            givenPage()
            openPage(page)
            expectEqual(initialPositions(for: page), [6])
        }

        test("choosing a gem also makes the first letter big") {
            givenPage("Ruby")
            try choose("Emerald", in: slashMenu("Illuminated Initial"))
            expect(initialEnabled)
            let colour = editor.textStorage!.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor
            expectEqual(colour, NSColor(rgb: 0x0E9F6E))
        }

        test("the signature is one paragraph in a cursive font") {
            givenPage("One lamp stays on.\n\nV.")
            try choose("Cursive Paragraph", in: slashMenu("Signature"))
            expectEqual(font(at: 20).fontName, "SnellRoundhand")
            expect(font(at: 0).fontName != "SnellRoundhand")
        }
    }

    private func font(at position: Int) -> NSFont {
        editor.textStorage!.attribute(.font, at: position, effectiveRange: nil) as! NSFont
    }
}
