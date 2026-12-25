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
        var time = 1.0
        var last = slow
        // Ten fast keys: softer each time, in small steps, down to less than half.
        for _ in 0..<10 {
            time += 0.07
            let next = d.gain(at: time, down: true, repeated: false)
            precondition(next < last && next > last * 0.75)
            last = next
        }
        precondition(last < slow * 0.4)
        precondition(d.gain(at: time + 0.03, down: true, repeated: true) == 0)
        // The small gap between two words must not make the sound jump back up.
        time += 0.2
        precondition(d.gain(at: time, down: true, repeated: false) < last * 1.5)
        precondition(d.gain(at: time + 6, down: true, repeated: false) > slow * 0.98)
        print("PASS highlight edits, removal, reload, typing dynamics")
    }
}
