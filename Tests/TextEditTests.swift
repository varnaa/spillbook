import Foundation

func testTextEdits() {
    let text = "First\nSecond\nThird"
    func edit(_ start: Int, _ length: Int, _ replacement: String) -> TextEdit {
        TextEdit(text: text, range: NSRange(location: start, length: length), replacement: replacement)
    }
    func mark(_ start: Int, _ end: Int) -> Mark { Mark(start: start, end: end, rgb: 1) }

    test("a highlight moves with the text before it and ignores the text after it") {
        expectEqual(edit(0, 0, "ab").moved(mark(6, 12)), mark(8, 14))
        expectEqual(edit(13, 0, "ab").moved(mark(6, 12)), mark(6, 12))
    }

    test("a highlight grows when its own words are edited") {
        expectEqual(edit(8, 0, "ab").moved(mark(6, 12)), mark(6, 14))
    }

    test("a highlight keeps what is left of it") {
        expectEqual(edit(8, 8, "").moved(mark(6, 12)), mark(6, 8))
        expectEqual(edit(2, 6, "").moved(mark(6, 12)), mark(2, 6))
        expectEqual(edit(5, 8, "").moved(mark(6, 12)), nil)
    }

    test("a styled paragraph moves when lines are added or removed before it") {
        expectEqual(edit(0, 0, "New\n").movedParagraph(6), 10)
        expectEqual(edit(0, 6, "").movedParagraph(6), 0)
        expectEqual(edit(0, 6, "").movedParagraph(13), 7)
    }

    test("a styled paragraph stays when typing at its start, and a new line there pushes it down") {
        expectEqual(edit(6, 0, "x").movedParagraph(6), 6)
        expectEqual(edit(6, 0, "\n").movedParagraph(6), 7)
    }

    test("a styled paragraph is forgotten when its whole line is removed") {
        expectEqual(edit(6, 7, "").movedParagraph(6), nil)
        expectEqual(edit(3, 7, "").movedParagraph(6), nil)
    }

    test("a thread's place moves with the text before it") {
        expectEqual(edit(0, 0, "Zero ").moved(6), 11)
        expectEqual(edit(0, 3, "").moved(6), 3)
        expectEqual(edit(4, 5, "").moved(6), 4)
        expectEqual(edit(6, 0, "x").moved(6), 6)
    }

    test("damaged places past the end of the text are dropped, not counted with") {
        expectEqual(edit(3, 0, "x").moved(mark(0, .max)), nil)
        expectEqual(edit(0, 0, "x").movedParagraph(.max), nil)
        expectEqual(edit(0, 0, "x").moved(Int.max), 19)
    }

    test("letters outside the basic set count as they do in the editor") {
        expectEqual(edit(0, 0, "🌙").moved(mark(6, 12)), mark(8, 14))
    }
}
