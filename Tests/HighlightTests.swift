import Cocoa

extension Workspace {
    func testMarks() {
        newPage()
        editor.string = "Rain on the roof."
        let menu = NSMenu()
        addInkMenu(menu)
        let colors = menu.items[0].submenu!.items
        editor.setSelectedRange(NSRange(location: 0, length: 4))
        highlight(colors[0])
        editor.insertText("Soft ", replacementRange: NSRange(location: 0, length: 0))
        precondition(marks.first == [5, 9, colors[0].tag])
        let page = currentID
        newPage()
        precondition(marks.isEmpty)
        pages.select(pages.itemArray.first(where: { $0.representedObject as? String == page })!)
        selectPage()
        precondition(marks.first?[0] == 5)
        editor.setSelectedRange(NSRange(location: 5, length: 4))
        highlight(colors.last!)
        precondition(marks.isEmpty && editor.string == "Soft Rain on the roof.")
        var d = TypingDynamics()
        let slow = d.gain(at: 1, down: true, repeated: false)
        _ = d.gain(at: 1.06, down: true, repeated: false)
        precondition(d.gain(at: 1.12, down: true, repeated: false) < slow * 0.5)
        precondition(d.gain(at: 1.15, down: true, repeated: true) == 0)
        precondition(d.gain(at: 2, down: true, repeated: false) == slow)
        print("PASS highlight edits, removal, reload, typing dynamics")
    }
}
