import Cocoa

extension Workspace {
    func testWindow() {
        // AppKit skips a delegate method without complaint if it cannot see it.
        test("AppKit can reach every delegate method") {
            for name in [
                "applicationDidFinishLaunching:", "applicationShouldTerminate:",
                "applicationShouldTerminateAfterLastWindowClosed:", "windowShouldClose:", "windowDidResize:",
                "windowWillReturnFieldEditor:toObject:", "textDidChange:",
                "textView:shouldChangeTextInRange:replacementString:", "controlTextDidChange:", "validateMenuItem:",
            ] {
                expect(responds(to: NSSelectorFromString(name)), name)
            }
        }

        test("the title of a new page is in the middle of the window") {
            givenPage()
            expectTitleInTheMiddle()
        }

        test("the title stays in the middle with a divider under it") {
            givenPage()
            setPageStyle(.divider, to: "Diamond")
            expectTitleInTheMiddle()
        }

        test("the header hides while writing and returns when the pointer reaches it") {
            givenPage("a")
            expectEqual(header.alphaValue, 0)
            let pointer = header.convert(NSPoint(x: 20, y: 20), to: nil)
            app.sendEvent(mouseEvent(.mouseMoved, at: pointer, in: window))
            expectEqual(header.alphaValue, 1)
        }

        test("moving to the title drops the selection in the text") {
            givenPage("Hi\n")
            editor.selectAll(nil)
            window.makeFirstResponder(titleField)
            expectEqual(editor.selectedRange().length, 0)
        }

        test("the title is edited in the page's own ink and drawn in full") {
            givenPage()
            window.makeFirstResponder(titleField)
            let field = titleField.currentEditor() as! NSTextView
            field.insertText("Hello", replacementRange: field.selectedRange())
            expect(field === titleEditor)
            expectEqual(field.string, "Hello")
            expectEqual(field.selectedTextAttributes[.foregroundColor] as? NSColor, theme.ink)
            let layout = field.layoutManager!
            layout.ensureLayout(for: field.textContainer!)
            let words = layout.usedRect(for: field.textContainer!)
                .offsetBy(dx: field.textContainerOrigin.x, dy: field.textContainerOrigin.y)
            expect(field.visibleRect.minY <= words.minY && field.visibleRect.maxY >= words.maxY, "cut off")
            window.makeFirstResponder(editor)
            expectEqual(editor.string, "")
        }
    }

    private func expectTitleInTheMiddle(line: UInt = #line) {
        let content = window.contentView!
        content.layoutSubtreeIfNeeded()
        let title = titleField.convert(titleField.bounds, to: content)
        expect(abs(title.midX - content.bounds.midX) < 1, "off to the side", line: line)
        expect(abs(title.midY - content.bounds.midY) < 2, "too high or low", line: line)
    }
}
