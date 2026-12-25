import Cocoa

// The pocket, the back of a page and threads.
extension Workspace {
    func testStrayThoughts() {
        test("a thought is typed beside the cursor and kept with Return") {
            givenPage("Good line")
            pocketThought()
            note.insertText("Buy milk", replacementRange: note.selectedRange())
            note.doCommand(by: #selector(NSResponder.insertNewline(_:)))
            expect(!cursorNote.isOpen && window.firstResponder === editor)
            expectEqual(pocket, ["Buy milk"])
            expectEqual(editor.string, "Good line")
        }

        test("Escape throws the thought away") {
            givenPage()
            pocketThought()
            note.insertText("Dropped", replacementRange: note.selectedRange())
            note.doCommand(by: #selector(NSResponder.cancelOperation(_:)))
            expect(!cursorNote.isOpen)
            expectEqual(pocket, [])
        }

        test("a thought left open is kept with the page it was written on") {
            let page = givenPage()
            pocketThought()
            note.insertText("Clicked away", replacementRange: note.selectedRange())
            givenPage()
            expect(!cursorNote.isOpen)
            expectEqual(pocket, [])
            openPage(page)
            expectEqual(pocket, ["Clicked away"])
        }

        test("taking a thought out of the pocket moves it onto the page") {
            let page = givenPage("Good line")
            addToPocket("Buy milk ", ofPage: page)
            addToPocket("Call home", ofPage: page)
            placeCursor(at: 0)
            try choose("Buy milk", in: slashMenu("Pocket"))
            expectEqual(editor.string, "Buy milk Good line")
            expectEqual(try savedText(page), editor.string)
            expectEqual(pocket, ["Call home"])
        }

        test("undo puts a thought back in the pocket, and redo takes it out again") {
            let page = givenPage()
            addToPocket("Buy milk", ofPage: page)
            try choose("Buy milk", in: slashMenu("Pocket"))
            editor.undoManager?.undo()
            expectEqual(editor.string, "")
            expectEqual(pocket, ["Buy milk"])
            editor.undoManager?.redo()
            expectEqual(editor.string, "Buy milk")
            expectEqual(pocket, [])
        }

        test("a thought on an empty page has the line spacing of the page") {
            let page = givenPage()
            addToPocket("Buy milk", ofPage: page)
            try choose("Buy milk", in: slashMenu("Pocket"))
            let style = editor.textStorage!.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle
            expectEqual(style?.lineSpacing, editor.defaultParagraphStyle?.lineSpacing)
        }

        test("the box opens where it can be seen, above the line when there is no room below") {
            givenPage(String(repeating: "word\n", count: 80))
            editor.scroll(.zero)
            pocketThought()
            expect(editor.visibleRect.contains(cursorNote.frame), "off the screen")
            cursorNote.dismiss()
            prefs.set(false, forKey: Setting.typewriterScrolling)
            defer { prefs.set(true, forKey: Setting.typewriterScrolling) }
            placeCursor(at: 200)
            pocketThought()
            let below = cursorNote.frame
            cursorNote.dismiss()
            editor.scroll(NSPoint(x: 0, y: below.minY - editor.visibleRect.height))
            pocketThought()
            expect(editor.visibleRect.contains(cursorNote.frame), "below the window")
            expect(cursorNote.frame.maxY < below.minY, "not above the line")
            cursorNote.dismiss()
        }

        test("the box stays beside the cursor when the window changes size") {
            givenPage(String(repeating: "word\n", count: 60))
            let size = window.contentView!.frame.size
            window.setContentSize(NSSize(width: 800, height: 560))
            resize()
            pocketThought()
            window.setContentSize(size)
            resize()
            let moved = cursorNote.frame
            cursorNote.dismiss()
            pocketThought()
            expect(abs(cursorNote.frame.minY - moved.minY) < 1, "left behind")
            cursorNote.dismiss()
        }

        test("a click on the edge of the box does not move the cursor in the page") {
            givenPage("One two three")
            placeCursor(at: 3)
            pocketThought()
            expect(cursorNote.hitTest(NSPoint(x: cursorNote.frame.minX + 3, y: cursorNote.frame.midY)) === cursorNote)
            cursorNote.mouseDown(with: mouseEvent(.leftMouseDown, in: window))
            expect(cursorNote.isOpen)
            expectEqual(editor.selectedRange().location, 3)
            cursorNote.dismiss()
        }

        test("undo in an empty box leaves the page alone") {
            givenPage()
            type("Good line")
            pocketThought()
            window.perform(Selector(("undo:")), with: nil)
            expectEqual(editor.string, "Good line")
            expect(note.undoManager !== editor.undoManager)
            cursorNote.dismiss()
        }

        test("the back is a plain page of its own that shares the pocket and is not in the list") {
            let front = givenPage("Front")
            addToPocket("Buy milk", ofPage: front)
            let listed = pages.numberOfItems
            turnPageOver()
            expect(isOnBack && !titleField.isEditable)
            expectEqual(editor.string, "")
            expectEqual(pages.numberOfItems, listed)
            expectEqual(pages.selectedItem?.representedObject as? String, front)
            expectEqual(pocket, ["Buy milk"])
            type("Mess")
            turnPageOver()
            expectEqual(editor.string, "Front")
            turnPageOver()
            expectEqual(editor.string, "Mess")
            openPage(front)
            expectEqual(editor.string, "Front")
        }

        test("lifting copies the chosen words to the end of the front") {
            givenPage("Good line")
            expect(try !validateMenuItem(item("Lift to the Front", in: barMenu("Journal"))), "nothing to lift")
            turnPageOver()
            type("messy\nkeep this\nmore mess")
            select("keep this")
            try choose("Lift to the Front", in: barMenu("Journal"))
            expect(!isOnBack)
            expectEqual(editor.string, "Good line\nkeep this")
            turnPageOver()
            expectEqual(editor.string, "messy\nkeep this\nmore mess")
        }

        test("a thread waits at its place in the text and leaves when writing starts") {
            let page = givenPage("One two three")
            placeCursor(at: 4)
            leaveThread()
            note.insertText("the harbour", replacementRange: note.selectedRange())
            note.doCommand(by: #selector(NSResponder.insertNewline(_:)))
            placeCursor(at: 0)
            type("Zero ")
            givenPage()
            expect(threadCue.isHidden)
            openPage(page)
            expect(!threadCue.isHidden)
            expectEqual(threadCue.text, "the harbour")
            expectEqual(editor.selectedRange().location, 9)
            type("x")
            expect(threadCue.isHidden && thread == nil)
        }

        test("a new thread replaces one that is still showing") {
            let page = givenPage("One")
            thread = PageThread(cue: "old", position: 0)
            givenPage()
            openPage(page)
            leaveThread()
            note.insertText("new", replacementRange: note.selectedRange())
            note.doCommand(by: #selector(NSResponder.insertNewline(_:)))
            type("x")
            expectEqual(thread?.cue, "new")
        }

        test("a thread is scrolled to with typewriter scrolling off") {
            prefs.set(false, forKey: Setting.typewriterScrolling)
            defer { prefs.set(true, forKey: Setting.typewriterScrolling) }
            let page = givenPage(String(repeating: "word\n", count: 80))
            thread = PageThread(cue: "the harbour", position: 0)
            givenPage(String(repeating: "word\n", count: 80))
            editor.scrollRangeToVisible(editor.selectedRange())
            openPage(page)
            expect(editor.visibleRect.minY < 100, "still at \(editor.visibleRect.minY)")
        }

        test("lifting a line leaves the front's thread waiting") {
            givenPage("One two")
            thread = PageThread(cue: "the harbour", position: 3)
            turnPageOver()
            type("from the back")
            liftToFront()
            expectEqual(editor.string, "One two\nfrom the back")
            expect(!threadCue.isHidden)
            expectEqual(thread?.position, 3)
        }
    }

    // The field that is open beside the cursor.
    private var note: NSTextView { window.firstResponder as! NSTextView }
}
