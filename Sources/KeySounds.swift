import AVFoundation
import AppKit

enum MouseTone: String, CaseIterable {
    case classic = "Classic"
    case soft = "Soft"
    case deep = "Deep"

    var rate: Float {
        switch self {
        case .classic: return 1
        case .soft: return 1.15
        case .deep: return 0.75
        }
    }

    var gain: Float {
        switch self {
        case .classic: return 1
        case .soft: return 0.55
        case .deep: return 0.9
        }
    }
}

// Plays a recording for each key and mouse button.
final class KeySounds {
    var pack = packs[0] {
        didSet { if pack != oldValue { library.warmUp(folder: pack) } }
    }
    var volume: Float = 0.5
    // Softer at speed and slightly different at every key, as on a real keyboard.
    var isNatural = true
    // For days when every key is too much: letters are silent, the end of a sentence and a new line still sound.
    var onlyStops = false
    var mouseClicks = true
    var mouseTone = MouseTone.classic
    var mouseLevel: Float = 1
    var distinctBackspace = true
    // Nil when the backspace key belongs to the same keyboard as the others.
    var backspacePack: String?
    var backspaceLevel: Float = 1
    // Set by the tests, so a run plays every recording without being heard.
    var isMuted = false

    private struct Sound {
        var folder: String
        var key: String
        var phase: String
        var gain: Float = 1
        var rate: Float = 1
    }

    private let library = SoundLibrary(root: Bundle.main.resourceURL!.appendingPathComponent("Sounds"))
    private var dynamics = TypingDynamics()
    private var lastRecording: Recording?
    private var ringing: [AVAudioPlayer] = []

    init() {
        library.warmUp(folder: pack)
        library.warmUp(folder: "Mouse")
    }

    @discardableResult func play(_ event: NSEvent) -> Bool {
        switch event.type {
        case .keyDown, .keyUp: return playKey(event)
        case .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp: return playMouse(event)
        default: return false
        }
    }

    private func playMouse(_ event: NSEvent) -> Bool {
        guard mouseClicks else { return false }
        let isLeft = event.type == .leftMouseDown || event.type == .leftMouseUp
        let isDown = event.type == .leftMouseDown || event.type == .rightMouseDown
        let sound = Sound(
            folder: "Mouse", key: isLeft ? "left" : "right", phase: isDown ? "down" : "up",
            gain: mouseLevel * mouseTone.gain, rate: mouseTone.rate)
        let recordings = library.recordings(folder: sound.folder, key: sound.key, phase: sound.phase)
        guard let player = recordings.randomElement()?.nextPlayer() else { return false }
        return start(player, sound)
    }

    private func playKey(_ event: NSEvent) -> Bool {
        if onlyStops && !isStop(event) { return false }
        var sound = sound(for: event)
        if isNatural {
            let isDown = event.type == .keyDown
            let level = dynamics.gain(at: event.timestamp, down: isDown, repeated: isDown && event.isARepeat)
            guard level > 0 else { return false }
            sound.gain *= level * Float.random(in: 0.90...1.0)
            sound.rate = 1 + (Float(event.keyCode % 11) - 5) * 0.004 + Float.random(in: -0.012...0.012)
            if isDown { softenRinging() }
        }
        var recordings = library.recordings(folder: sound.folder, key: sound.key, phase: sound.phase)
        // The same recording twice in a row sounds like a machine.
        if isNatural && recordings.count > 1 { recordings.removeAll { $0 === lastRecording } }
        guard let recording = recordings.randomElement(), let player = recording.nextPlayer() else { return false }
        if isNatural {
            lastRecording = recording
            ringing.removeAll { $0 === player }
            ringing.append(player)
        }
        return start(player, sound)
    }

    private func sound(for event: NSEvent) -> Sound {
        var sound = Sound(folder: pack, key: "default", phase: event.type == .keyDown ? "down" : "up")
        switch event.keyCode {
        case KeyCode.space: sound.key = "space"
        case KeyCode.returnKey, KeyCode.enter: sound.key = "enter"
        case KeyCode.backspace, KeyCode.forwardDelete:
            guard distinctBackspace else { break }
            sound.key = "backspace"
            sound.folder = backspacePack ?? pack
            sound.gain = backspaceLevel
        default: break
        }
        return sound
    }

    // A new key hides the tail of the one before it.
    private func softenRinging() {
        ringing.removeAll { !$0.isPlaying }
        for player in ringing { player.setVolume(player.volume * 0.35, fadeDuration: 0.035) }
    }

    private func start(_ player: AVAudioPlayer, _ sound: Sound) -> Bool {
        player.stop()
        player.currentTime = 0
        player.rate = sound.rate
        player.volume = isMuted ? 0 : min(1, max(0, volume * sound.gain))
        return player.play()
    }

    private func isStop(_ event: NSEvent) -> Bool {
        [KeyCode.returnKey, KeyCode.enter].contains(event.keyCode)
            || [".", "!", "?"].contains(event.characters)
    }

    // A letter, a space, a backspace and Return, then a click.
    func preview() {
        let keys = [KeyCode.a, KeyCode.space, KeyCode.backspace, KeyCode.returnKey]
        for (index, code) in keys.enumerated() {
            playLater(after: Double(index) * 0.18) {
                NSEvent.keyEvent(
                    with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: 0, context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false,
                    keyCode: code)
            }
        }
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            playLater(after: 0.8) {
                NSEvent.mouseEvent(
                    with: type, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)
            }
        }
    }

    // The event is made when it is played, because the time between keys sets how loud they are.
    private func playLater(after delay: TimeInterval, _ makeEvent: @escaping () -> NSEvent?) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            if let event = makeEvent() { self?.play(event) }
        }
    }
}

// Where the keys are on a Mac keyboard, whatever is printed on them.
private enum KeyCode {
    static let a: UInt16 = 0
    static let returnKey: UInt16 = 36
    static let space: UInt16 = 49
    static let backspace: UInt16 = 51
    static let enter: UInt16 = 76
    static let forwardDelete: UInt16 = 117
}
