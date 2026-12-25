import Cocoa

enum PaperTexture: String, CaseIterable {
    case none = "None"
    case parchment = "Parchment"
    case agedIvory = "Aged Ivory"
    case linen = "Linen"
    case fadedStationery = "Faded Stationery"

    private static let tileSize = 128

    // One small picture, repeated across the page.
    func makeTile() -> NSColor? {
        switch self {
        case .none: return nil
        case .parchment: return makeTile(strength: 0.065) { Self.drawFibres(count: 650, widths: 2...5) }
        case .agedIvory: return makeTile(strength: 0.065) { Self.drawFibres(count: 350, widths: 1...1) }
        case .linen: return makeTile(strength: 0.032, draw: Self.drawWeave)
        case .fadedStationery: return makeTile(strength: 0.035) { Self.drawFibres(count: 180, widths: 1...1) }
        }
    }

    private func makeTile(strength: CGFloat, draw: () -> Void) -> NSColor {
        let image = NSImage(size: NSSize(width: Self.tileSize, height: Self.tileSize))
        image.lockFocus()
        NSColor.brown.withAlphaComponent(strength).setFill()
        draw()
        image.unlockFocus()
        return NSColor(patternImage: image)
    }

    private static func drawWeave() {
        for line in stride(from: 0, to: tileSize, by: 4) {
            NSRect(x: line, y: 0, width: 1, height: tileSize).fill()
            NSRect(x: 0, y: line, width: tileSize, height: 1).fill()
        }
    }

    private static func drawFibres(count: Int, widths: ClosedRange<CGFloat>) {
        var random = SteadyRandom(seed: 47)
        let room = CGFloat(tileSize - 3)
        for _ in 0..<count {
            let x = random.next() * room
            let y = random.next() * room
            let extra = widths.upperBound > widths.lowerBound ? random.next() : 0
            let width = widths.lowerBound + extra * (widths.upperBound - widths.lowerBound)
            NSRect(x: x, y: y, width: width, height: 1).fill()
        }
    }
}

// Numbers from 0 to 1 that come in the same order every time, so paper and stars do not change between drawings.
struct SteadyRandom {
    private var state: Int

    init(seed: Int) { state = seed }

    mutating func next() -> CGFloat {
        state = (state * 48271) % 2_147_483_647
        return CGFloat(state % 1000) / 1000
    }
}
