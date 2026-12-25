import Cocoa

extension Workspace {
    func testColourMeanings() {
        let lagoon = highlightColours[0]
        let rose = highlightColours[1]

        test("a named colour shows its meaning in the menu, and a blank name removes it") {
            setMeaning(" Keep ", of: rose)
            expect(try slashMenu("Highlighter").items.contains { $0.title == "Rose: Keep" })
            setMeaning("  ", of: rose)
            expectEqual(colourTitle(rose), "Rose")
        }

        test("one colour is read from both sides of every page, in order") {
            let page = givenPage("Keep me. Not me. And me.")
            marks = [
                Mark(start: 17, end: 24, rgb: rose.rgb), Mark(start: 0, end: 8, rgb: rose.rgb),
                Mark(start: 9, end: 16, rgb: lagoon.rgb),
            ]
            turnPageOver()
            type("Me too.")
            marks = [Mark(start: 0, end: 7, rgb: rose.rgb)]
            titles[page] = "Front"
            givenPage()
            let found = passages(in: rose).filter { [page, backID(of: page)].contains($0.page) }
            expectEqual(found.map(\.text), ["Keep me.", "And me.", "Me too."])
            colourReader.fill(with: found, colour: .red, pageTitle: sideTitle)
            expectEqual(
                colourReader.text.string, "Front\nKeep me.\nAnd me.\nFront, back of the page\nMe too.\n")
        }

        test("clicking a passage goes back to where it was written") {
            var opened: Passage?
            let passage = Passage(page: "a.md", location: 3, text: "here")
            colourReader.fill(with: [passage], colour: .red, pageTitle: { $0 })
            colourReader.open = { opened = $0 }
            expect(colourReader.textView(colourReader.text, clickedOnLink: 0, at: 0))
            expectEqual(opened?.location, 3)
            expect(!colourReader.textView(colourReader.text, clickedOnLink: 5, at: 0))
        }
    }
}
