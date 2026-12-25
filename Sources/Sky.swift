import Cocoa

// Sits behind the page. One planet rises on the left and sets on the right, moved along by typing.
final class Sky: NSView {
    var moves = true
    var isBehindText = false {
        didSet { if isBehindText != oldValue { needsDisplay = true } }
    }
    private(set) var progress: CGFloat = 0.5
    private var planet: Planet?
    private var ink = NSColor.white
    private var shown: CGFloat = 0.5
    private var timer: Timer?
    private let step: CGFloat = 1 / 160

    override var isOpaque: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func show(_ planet: Planet?, ink: NSColor) {
        self.planet = planet
        self.ink = ink
        isHidden = planet == nil
        needsDisplay = true
    }

    // Grows with the window, so the planet does not look lost on a full screen.
    var planetSize: CGFloat { max(150, bounds.height * 3 / 14) }

    // The highest point the planet reaches.
    var top: CGFloat { orbit.maxY + planetSize / 2 }

    private var orbit: NSRect {
        let width = bounds.width * 0.86
        let height = bounds.height * 0.52
        return NSRect(x: bounds.midX - width / 2, y: -height / 2 - planetSize / 2, width: width, height: height)
    }

    private func position(at progress: CGFloat) -> NSPoint {
        // Stops just short of the horizon at both ends, so the planet is never gone for long.
        let angle = CGFloat.pi * (0.89 - 0.78 * progress)
        return NSPoint(
            x: orbit.midX + cos(angle) * orbit.width / 2, y: orbit.midY + sin(angle) * orbit.height / 2)
    }

    // One key moves the planet one small step. Past the right edge it rises again on the left.
    func advance() {
        guard moves, planet != nil else { return }
        progress += step
        if progress > 1 {
            progress -= 1
            shown = progress
            needsDisplay = true
        }
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] timer in
            guard let self else { return timer.invalidate() }
            self.glide()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func glide() {
        let before = planetRect
        shown += (progress - shown) * 0.08
        if abs(progress - shown) < 0.0002 {
            shown = progress
            timer?.invalidate()
            timer = nil
        }
        setNeedsDisplay(before.union(planetRect).insetBy(dx: -planetSize / 2, dy: -planetSize / 2))
    }

    private var planetRect: NSRect {
        let center = position(at: shown)
        return NSRect(
            x: center.x - planetSize / 2, y: center.y - planetSize / 2, width: planetSize, height: planetSize)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let planet else { return }
        let strength: CGFloat = isBehindText ? 0.3 : 1
        ink.withAlphaComponent(0.2 * strength).setStroke()
        let path = NSBezierPath(ovalIn: orbit)
        path.lineWidth = 1
        path.stroke()
        drawStars(strength: strength)
        drawGlow(strength: strength)
        planet.image?.draw(in: planetRect, from: .zero, operation: .sourceOver, fraction: strength)
    }

    private func drawGlow(strength: CGFloat) {
        let glow = NSGradient(starting: ink.withAlphaComponent(0.22 * strength), ending: ink.withAlphaComponent(0))
        let center = NSPoint(x: planetRect.midX, y: planetRect.midY)
        glow?.draw(
            fromCenter: center, radius: planetSize * 0.2, toCenter: center, radius: planetSize * 0.95, options: [])
    }

    // The same stars every time, kept to the lower part of the window.
    private func drawStars(strength: CGFloat) {
        var random = SteadyRandom(seed: 27)
        for _ in 0..<60 {
            let size = 1.2 + random.next() * 2.2
            let x = random.next() * bounds.width
            let y = random.next() * bounds.height * 0.38
            ink.withAlphaComponent((0.3 + random.next() * 0.5) * strength).setFill()
            NSBezierPath(ovalIn: NSRect(x: x, y: y, width: size, height: size)).fill()
        }
    }
}
