import Cocoa

extension Workspace {
    func testWorkspace() {
        editor.insertText("Spillbook — test", replacementRange: NSRange(location: 0, length: 0))
        let recovered = try! String(contentsOf: draft, encoding: .utf8)
        precondition(recovered == "Spillbook — test")
        for item in choices
        where item.representedObject == nil
            && (themes.contains(where: { $0.0 == item.title }) || packs.contains(item.title))
        {
            command(item)
            precondition(item.state == .on)
        }
        for pack in packs {
            audio.pack = pack
            for code: UInt16 in [0, 49, 36, 51] {
                let key = NSEvent.keyEvent(
                    with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                    context: nil, characters: "a", charactersIgnoringModifiers: "a", isARepeat: false, keyCode: code)!
                precondition(audio.play(key), "No playback for \(pack) \(code)")
            }
        }
        for type: NSEvent.EventType in [.leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp] {
            precondition(
                audio.play(
                    NSEvent.mouseEvent(
                        with: type, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                        context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!))
        }
        let original = currentID
        newPage()
        let second = currentID
        precondition(original != second)
        editor.insertText("Second page", replacementRange: NSRange(location: 0, length: 0))
        titles[original] = "Duplicate"
        titles[second] = "Duplicate"
        persistTitles()
        refreshPages()
        pages.select(pages.itemArray.first(where: { $0.representedObject as? String == original })!)
        selectPage()
        precondition(editor.string == "Spillbook — test")
        precondition(try! String(contentsOf: drafts.appendingPathComponent(second), encoding: .utf8) == "Second page")
        loadTitles()
        precondition(titles[original] == titles[second])
        editor.setSelectedRange(NSRange(location: 0, length: 0))
        editor.insertBlock?("❝  Quote  ❞\n")
        precondition((editor.string as NSString).substring(with: editor.selectedRange()) == "Quote")
        editor.insertText("My words", replacementRange: editor.selectedRange())
        precondition(editor.string.hasPrefix("❝  My words  ❞"))
        precondition(editor.isAutomaticSpellingCorrectionEnabled && !editor.isContinuousSpellCheckingEnabled)
        precondition(pages.numberOfItems == 2)
        precondition(Set(pages.itemTitles).count == 2)
        for item in choices where item.representedObject != nil {
            command(item)
            precondition(item.state == .on)
        }
        precondition(audio.mouseStyle == "Deep" && audio.backspacePack == packs.last)
        precondition(audio.mouseLevel == 0 && audio.backspaceLevel == 0)
        newPage()
        window.makeFirstResponder(editor)
        window.contentView?.layoutSubtreeIfNeeded()
        let content = window.contentView!
        titleField.stringValue = "Saturday 19th December, 4:25 pm"
        content.layoutSubtreeIfNeeded()
        let field = titleField.convert(titleField.bounds, to: content)
        precondition(abs(field.midX - content.bounds.midX) < 1 && titleField.alignment == .center)
        precondition(abs(field.midY - content.bounds.midY) < 2)
        titleField.stringValue = ""
        let key = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
            context: nil, characters: "a", charactersIgnoringModifiers: "a", isARepeat: false, keyCode: 0)!
        editor.keyDown(with: key)
        precondition(editor.string == "a")
        prefs.set(true, forKey: "autoCapitalize")
        editor.string = ""
        editor.setSelectedRange(NSRange(location: 0, length: 0))
        editor.keyDown(with: key)
        editor.keyDown(with: key)
        precondition(editor.string == "Aa")
        prefs.set(false, forKey: "autoCapitalize")
        precondition(!initialEnabled)
        editor.setSelectedRange(NSRange(location: 0, length: 0))
        toggleInitial()
        precondition(initialEnabled)
        let storage = editor.textStorage!
        func pointSize(_ i: Int) -> CGFloat {
            (storage.attribute(.font, at: i, effectiveRange: nil) as! NSFont).pointSize
        }
        precondition(pointSize(0) > pointSize(1) && pointSize(1) == bodyFont.pointSize)
        precondition(header.alphaValue == 0 && !header.isHidden)
        let top = header.convert(NSPoint(x: 20, y: 20), to: nil)
        app.sendEvent(
            NSEvent.mouseEvent(
                with: .mouseMoved, location: top, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                context: nil, eventNumber: 0, clickCount: 0, pressure: 0)!)
        precondition(header.alphaValue == 1)
        let beforeInitial = editor.string
        toggleInitial()
        precondition(!initialEnabled && editor.string == beforeInitial)
        precondition(pointSize(0) == bodyFont.pointSize)
        let styledPage = currentID
        editor.toggleMenuInitial(NSMenuItem())
        newPage()
        precondition(!initialEnabled)
        pages.select(pages.itemArray.first(where: { $0.representedObject as? String == styledPage })!)
        selectPage()
        precondition(initialEnabled && editor.string == beforeInitial && pointSize(0) > pointSize(1))
        let styleMenu = NSMenu()
        appendStyleMenus(to: styleMenu)
        let diamond = styleMenu.items.compactMap(\.submenu).first(where: { $0.title == "Title Divider" })!.items.first(
            where: { ($0.representedObject as? [String]) == ["divider", "Diamond"] })!
        selectPageStyle(diamond)
        precondition(abs(titleField.convert(titleField.bounds, to: content).midY - content.bounds.midY) < 2)
        for name in fontNames.dropFirst() { precondition(pageFont(name, size: 15) != nil) }
        setPageStyle("texture", value: "Linen")
        setPageStyle("poetry", value: "Centered")
        setPageStyle("chapter", value: "Celestial")
        precondition(editor.paperTexture == "Linen" && dividerField.stringValue.contains("☾"))
        setPageStyle("texture", value: "None")
        setPageStyle("poetry", value: "Off")
        setPageStyle("chapter", value: "None")
        print("PASS aesthetic styles")
        print("PASS font availability, divider menu and centered title")
        setPageStyle("font", value: "Georgia")
        precondition(dividerField.stringValue == dividers["Diamond"] && bodyFont.fontName.contains("Georgia"))
        let styledID = currentID
        newPage()
        precondition(pageStyle("divider", defaultValue: "None") == "None")
        pages.select(pages.itemArray.first(where: { $0.representedObject as? String == styledID })!)
        selectPage()
        precondition(pageStyle("font", defaultValue: "Theme Default") == "Georgia")
        newPage()
        editor.string = "First\nSecond\nThird"
        editor.setSelectedRange(NSRange(location: 0, length: 0))
        toggleInitial()
        editor.setSelectedRange(NSRange(location: 6, length: 0))
        toggleInitial()
        precondition(initialPositions(for: currentID) == [0, 6])
        editor.insertText("New\n", replacementRange: NSRange(location: 0, length: 0))
        precondition(initialPositions(for: currentID) == [4, 10])
        editor.setSelectedRange(NSRange(location: 10, length: 0))
        toggleInitial()
        precondition(initialPositions(for: currentID) == [4])
        editor.setSelectedRange(NSRange(location: (editor.string as NSString).length, length: 0))
        editor.insertText("\n", replacementRange: editor.selectedRange())
        toggleInitial()
        let paragraphPage = currentID
        let savedPositions = initialPositions(for: paragraphPage)
        precondition(savedPositions.count == 2)
        newPage()
        pages.select(pages.itemArray.first(where: { $0.representedObject as? String == paragraphPage })!)
        selectPage()
        precondition(initialPositions(for: paragraphPage) == savedPositions)
        precondition(echoes("Lantern lantern and river river river.").first?.0 == "river")
        precondition(rhythm("One. Two words! Three small words?") == [1, 2, 3])
        precondition(!capsuleDate(Date(timeIntervalSince1970: 0)).isEmpty)
        let roomMenu = NSMenu()
        appendStyleMenus(to: roomMenu)
        precondition(roomMenu.item(withTitle: "Writing Room")?.submenu?.numberOfItems == 5)
        let beforeCapsule = editor.string
        editor.setSelectedRange(NSRange(location: (editor.string as NSString).length, length: 0))
        writingTool(NSMenuItem(title: "Time Capsule", action: nil, keyEquivalent: ""))
        precondition(editor.string.count > beforeCapsule.count)
        editor.string = "Hi\n"
        editor.setSelectedRange(NSRange(location: 0, length: 3))
        prefs.set(0, forKey: "theme")
        apply()
        titleField.stringValue = ""
        window.makeFirstResponder(titleField)
        precondition(titleField.focusRingType == .none && editor.selectedRange().length == 0)
        let activeTitle = titleField.currentEditor() as! NSTextView
        activeTitle.insertText("Hello", replacementRange: activeTitle.selectedRange())
        precondition(activeTitle.string == "Hello")
        activeTitle.selectAll(nil)
        precondition(activeTitle.selectedRange().length == 5)
        precondition(activeTitle === titleEditor)
        activeTitle.layoutManager!.ensureLayout(for: activeTitle.textContainer!)
        let glyphs = activeTitle.layoutManager!.usedRect(for: activeTitle.textContainer!)
        let drawn = glyphs.offsetBy(dx: activeTitle.textContainerOrigin.x, dy: activeTitle.textContainerOrigin.y)
        precondition(activeTitle.visibleRect.minY <= drawn.minY && activeTitle.visibleRect.maxY >= drawn.maxY)
        precondition(activeTitle.selectedTextAttributes[.foregroundColor] as? NSColor == titleEditor.ink)
        window.makeFirstResponder(editor)
        precondition(editor.string == "Hi\n")
        testMarks()
        newPage()
        editor.string = String(repeating: "Rain fell on the harbour. ", count: 25)
        apply()
        let layout = editor.layoutManager!
        layout.ensureLayout(for: editor.textContainer!)
        var checked = 0
        layout.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: layout.numberOfGlyphs)) {
            _, used, _, line, _ in
            let origin = self.editor.textContainerOrigin
            let point = NSPoint(x: origin.x + used.minX, y: origin.y + used.midY)
            let windowPoint = self.editor.convert(point, to: nil)
            let hit = self.editor.lineStart(at: self.editor.convert(windowPoint, from: nil))
            precondition(hit == layout.characterIndexForGlyph(at: line.location))
            checked += 1
        }
        precondition(checked > 2)
        print("PASS wrapped line leading edges", checked)
        newPage()
        window.makeFirstResponder(editor)
        prefs.set(3, forKey: "theme")
        editor.string = "At dusk the windows fill with sky.\nOne lamp stays on across the bay.\n\nV."
        titleField.stringValue = "The Last Ferry"
        editor.setSelectedRange((editor.string as NSString).range(of: "V."))
        setPageStyle("texture", value: "Linen")
        setPageStyle("chapter", value: "Celestial")
        setPageStyle("poetry", value: "Centered")
        let signature = styleMenu.item(withTitle: "Signature")!.submenu!.items.last!
        selectPageStyle(signature)
        let index = (editor.string as NSString).range(of: "V.").location
        precondition(
            (editor.textStorage!.attribute(.font, at: index, effectiveRange: nil) as? NSFont)?.fontName
                == "SnellRoundhand")
        precondition(
            (editor.textStorage!.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.alignment
                == .center)
        print("PASS title focus and inactive selection")
        print("PASS offline writing tools and capsule insertion")
        print("PASS paragraph selection, shifting, empty paragraph and reload")
        print("PASS page-specific slash action and capitalization defaults")
        print("PASS header visibility and display-only initial")
        print("PASS sound preferences and duplicate title labels")
        print("PASS quote insertion, spelling settings")
        print("PACKS", packs.joined(separator: " | "))
        print("PASS page switching, duplicate titles, draft recovery, 8 themes, \(packs.count) packs, mouse events")
    }
}
