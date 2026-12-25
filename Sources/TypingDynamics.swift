import Foundation

// Fast typing is played more softly, as a real keyboard sounds less distinct at speed.
struct TypingDynamics {
    private var previous: TimeInterval?
    private var speed: Float = 0
    mutating func gain(at time: TimeInterval, down: Bool, repeated: Bool) -> Float {
        if repeated { return 0 }
        if down {
            let gap = time - (previous ?? (time - 1))
            previous = time
            let target = Float(min(1, max(0, (0.26 - gap) / 0.19)))
            speed = gap > 0.45 ? 0 : 0.42 * speed + 0.58 * target
        }
        return (down ? 0.83 : 0.32) * (1 - 0.66 * speed)
    }
}
