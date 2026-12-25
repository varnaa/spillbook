import Cocoa

extension Workspace {
    func testPages() {
        test("a page saves as it is written") {
            let page = givenPage("Spillbook — test")
            expectEqual(try savedText(page), "Spillbook — test")
        }

        test("each page keeps its own text") {
            let first = givenPage("First page")
            let second = givenPage("Second page")
            openPage(first)
            expectEqual(editor.string, "First page")
            expectEqual(try savedText(second), "Second page")
        }

        test("pages with the same title are told apart in the list") {
            let first = givenPage()
            let second = givenPage()
            titles[first] = "Duplicate"
            titles[second] = "Duplicate"
            saveTitles()
            titles = [:]
            loadTitles()
            refreshPages()
            expect(pages.itemTitles.contains("Duplicate") && pages.itemTitles.contains("Duplicate (2)"))
        }

        test("choosing a page in the list opens it") {
            let first = givenPage("One")
            givenPage("Two")
            pages.select(pages.itemArray.first { $0.representedObject as? String == first })
            selectPage()
            expectEqual(editor.string, "One")
        }

        test("typing a title renames the page in the list") {
            givenPage()
            titleField.stringValue = "The Last Ferry"
            controlTextDidChange(Notification(name: NSControl.textDidChangeNotification, object: titleField))
            expectEqual(pages.titleOfSelectedItem, "The Last Ferry")
        }

        test("an imported page is a new page with the file's name") {
            let before = givenPage("Old")
            startPage(title: "Letter", text: "Dear V")
            expect(currentID != before)
            expectEqual(titleField.stringValue, "Letter")
            expectEqual(try savedText(currentID), "Dear V")
            expectEqual(try savedText(before), "Old")
        }

        test("a page that cannot be saved stays open and keeps its title") {
            let page = givenPage("Unsaved")
            let folder = drafts.path
            try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder)
            defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder) }
            hasWarnedAboutSaving = true
            newPage()
            expectEqual(currentID, page)
            expect(window.firstResponder === editor, "the title is being edited")
        }

        test("only a plain file name is accepted as the page to open") {
            expect(isPageID("A1.md") && isPageID("A1.md.back"))
            for id in ["../../notes.md", "/etc/hosts.md", "notes.txt", "", ".."] { expect(!isPageID(id), id) }
        }

        test("undo does not reach into the page before") {
            givenPage("Old")
            givenPage()
            expect(editor.undoManager?.canUndo != true)
        }
    }
}
