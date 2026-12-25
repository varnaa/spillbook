import Foundation

extension Workspace {
    func testWritingRoom() {
        test("echoes lists repeated words and leaves out small ones") {
            let found = echoes("Lantern lantern and and and river river river, once.")
            expectEqual(found.map(\.word), ["river", "lantern"])
            expectEqual(found.map(\.count), [3, 2])
        }

        test("rhythm counts the words in each sentence") {
            expectEqual(rhythm("One. Two words! Three small words?"), [1, 2, 3])
            expectEqual(rhythm(""), [])
        }

        test("a time capsule is written at the cursor") {
            givenPage("Today: ")
            try choose("Time Capsule", in: slashMenu("Writing Room"))
            expect(editor.string.hasPrefix("Today: ") && editor.string.count > 15)
        }
    }
}
