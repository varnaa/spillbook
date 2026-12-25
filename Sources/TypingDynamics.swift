import Foundation

// Fast typing is played more softly, as a real keyboard sounds less distinct at speed.
// The level glides over several keys, down as typing speeds up and back up as it slows, so it never jumps.
struct TypingDynamics {
    private var previous: TimeInterval?
    private var speed: Double = 0
    mutating func gain(at time: TimeInterval, down: Bool, repeated: Bool) -> Float {
        if repeated { return 0 }
        if down {
            let gap = max(0, time - (previous ?? (time - 10)))
            previous = time
            let target = min(1, max(0, (0.26 - gap) / 0.19))
            if target == 0 {
                speed *= exp(-(gap - 0.26))
            } else {
                speed += (target - speed) * (target > speed ? 0.28 : 0.15)
            }
        }
        return (down ? 0.83 : 0.32) * Float(1 - 0.75 * speed)
    }
}
