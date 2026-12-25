import Cocoa

// XCTest comes only with Xcode. This is the little that these tests need instead.
private(set) var failures = 0

func test(_ behaviour: String, _ body: () throws -> Void) {
    let before = failures
    do { try body() } catch { fail("threw \(error)", #file, #line) }
    print(failures == before ? "PASS" : "FAIL", behaviour)
}

func expect(_ condition: Bool, _ message: String = "", file: StaticString = #file, line: UInt = #line) {
    if !condition { fail(message, file, line) }
}

func expectEqual<Value: Equatable>(
    _ actual: Value, _ expected: Value, _ message: String = "", file: StaticString = #file, line: UInt = #line
) {
    if actual != expected { fail("\(message) got \(actual), expected \(expected)", file, line) }
}

private func fail(_ message: String, _ file: StaticString, _ line: UInt) {
    failures += 1
    print("  \(URL(fileURLWithPath: "\(file)").lastPathComponent):\(line)", message)
}

struct MissingItem: Error { let title: String }

extension Workspace {
    // MARK: Pages

    // A new page with this text on it, as if it had just been written.
    @discardableResult func givenPage(_ text: String = "") -> String {
        newPage()
        window.makeFirstResponder(editor)
        if !text.isEmpty { type(text) }
        return currentID
    }

    func type(_ text: String) {
        editor.insertText(text, replacementRange: editor.selectedRange())
    }

    func placeCursor(at position: Int) {
        editor.setSelectedRange(NSRange(location: position, length: 0))
    }

    func select(_ words: String) {
        editor.setSelectedRange((editor.string as NSString).range(of: words))
    }

    func savedText(_ id: String) throws -> String {
        try String(contentsOf: file(ofPage: id), encoding: .utf8)
    }

    // MARK: Menus

    // Chooses an item by its title, as a click would.
    func choose(_ title: String, in menu: NSMenu) throws {
        let item = try item(title, in: menu)
        guard validateMenuItem(item), let action = item.action else { return }
        app.sendAction(action, to: item.target, from: item)
    }

    func isTicked(_ title: String, in menu: NSMenu) throws -> Bool {
        let item = try item(title, in: menu)
        _ = validateMenuItem(item)
        return item.state == .on
    }

    func item(_ title: String, in menu: NSMenu) throws -> NSMenuItem {
        guard let item = menu.items.first(where: { $0.title.hasPrefix(title) }) else { throw MissingItem(title: title) }
        return item
    }

    func barMenu(_ title: String) throws -> NSMenu { try submenu(title, of: app.mainMenu!) }

    func slashMenu(_ title: String) throws -> NSMenu { try submenu(title, of: makeSlashMenu()) }

    func submenu(_ title: String, of menu: NSMenu) throws -> NSMenu {
        guard let submenu = try item(title, in: menu).submenu else { throw MissingItem(title: title) }
        return submenu
    }
}

func keyDown(_ characters: String, code: UInt16 = 0) -> NSEvent {
    NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
        characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)!
}

func mouseEvent(_ type: NSEvent.EventType, at location: NSPoint = .zero, in window: NSWindow? = nil) -> NSEvent {
    NSEvent.mouseEvent(
        with: type, location: location, modifierFlags: [], timestamp: 0, windowNumber: window?.windowNumber ?? 0,
        context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
}
