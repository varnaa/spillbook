import Cocoa

extension Workspace {
    func testHighlights() {
        let rose = highlightColours[1].rgb

        test("a highlight stays on its words, page by page, and never changes them") {
            let page = givenPage("Rain on the roof.")
            select("Rain")
            try choose("Rose", in: slashMenu("Highlighter"))
            placeCursor(at: 0)
            type("Soft ")
            expectEqual(marks, [Mark(start: 5, end: 9, rgb: rose)])
            givenPage()
            expectEqual(marks, [])
            openPage(page)
            expectEqual(marks, [Mark(start: 5, end: 9, rgb: rose)])
            expectEqual(editor.string, "Soft Rain on the roof.")
        }

        test("removing the middle of a highlight leaves both ends") {
            givenPage("Rain on the roof.")
            marks = [Mark(start: 0, end: 17, rgb: rose)]
            select("on the")
            try choose("Remove Highlight", in: slashMenu("Highlighter"))
            expectEqual(marks, [Mark(start: 0, end: 5, rgb: rose), Mark(start: 11, end: 17, rgb: rose)])
        }

        test("with nothing selected the whole paragraph is highlighted") {
            givenPage("One\nTwo\n")
            placeCursor(at: 5)
            try choose("Rose", in: slashMenu("Highlighter"))
            expectEqual(marks, [Mark(start: 4, end: 7, rgb: rose)])
            marks = []
            placeCursor(at: 8)
            try choose("Rose", in: slashMenu("Highlighter"))
            expectEqual(marks, [], "an empty line has nothing to highlight")
        }

        test("a line separator at the start of a paragraph does not shorten its highlight") {
            givenPage("One\n\u{2028}word")
            placeCursor(at: 6)
            try choose("Rose", in: slashMenu("Highlighter"))
            expectEqual(marks.last?.end, 9)
        }

        test("damaged highlight settings are ignored") {
            givenPage("Words")
            prefs.set([[3, 1, rose], [0, 2], [-1, 2, rose]], forKey: Setting.marks(onPage: currentID))
            expectEqual(marks, [])
        }
    }
}
