import AVFoundation
import AppKit

final class KeySounds {
    var natural = true
    private var dynamics = TypingDynamics()
    private var lastSample: ObjectIdentifier?
    private var ringing: [AVAudioPlayer] = []
    var pack = "Office Keyboard"
    var volume: Float = 0.5
    // Set by the tests, so a run plays every recording without being heard.
    var isMuted = false
    var mouse = true
    var distinctBackspace = true
    var mouseStyle = "Classic"
    var backspacePack = "Follow Keyboard"
    var mouseLevel: Float = 1
    var backspaceLevel: Float = 1
    private struct Config: Decodable {
        let sounds: [String: [String: [String]]]
    }
    private var clips: [String: [String: [String: [AVAudioPlayer]]]] = [:]
    private var nextPlayer: [ObjectIdentifier: Int] = [:]

    init() {
        guard let root = Bundle.main.resourceURL?.appendingPathComponent("Sounds"),
            let folders = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
        else { return }
        for folder in folders {
            guard let data = try? Data(contentsOf: folder.appendingPathComponent("config.json")),
                let config = try? JSONDecoder().decode(Config.self, from: data)
            else { continue }
            var sounds: [String: [String: [AVAudioPlayer]]] = [:]
            for (key, phases) in config.sounds {
                for (phase, files) in phases {
                    sounds[key, default: [:]][phase] = files.compactMap { file in
                        guard let player = try? AVAudioPlayer(contentsOf: folder.appendingPathComponent(file)) else {
                            return nil
                        }
                        player.enableRate = true
                        player.prepareToPlay()
                        let pool =
                            [player]
                            + (0..<3).compactMap { _ -> AVAudioPlayer? in
                                guard let copy = try? AVAudioPlayer(contentsOf: folder.appendingPathComponent(file))
                                else { return nil }
                                copy.enableRate = true
                                copy.prepareToPlay()
                                return copy
                            }
                        pools[ObjectIdentifier(player)] = pool
                        return player
                    }
                }
            }
            clips[folder.lastPathComponent] = sounds
        }
    }

    @discardableResult func play(_ event: NSEvent) -> Bool {
        var folder: String
        var gain: Float = 1
        var rate: Float = 1
        let key: String
        let phase: String
        switch event.type {
        case .keyDown, .keyUp:
            if natural {
                let down = event.type == .keyDown
                gain *= dynamics.gain(at: event.timestamp, down: down, repeated: down && event.isARepeat)
                guard gain > 0 else { return false }
                gain *= Float.random(in: 0.90...1.0)
                rate = 1 + (Float(event.keyCode % 11) - 5) * 0.004 + Float.random(in: -0.012...0.012)
                if down {
                    ringing.removeAll { !$0.isPlaying }
                    for tail in ringing {
                        tail.setVolume(tail.volume * 0.35, fadeDuration: 0.035)
                    }
                }
            }
            folder = pack
            phase = event.type == .keyDown ? "down" : "up"
            switch event.keyCode {
            case 49: key = "space"
            case 36, 76: key = "enter"
            case 51, 117:
                key = distinctBackspace ? "backspace" : "default"
                if distinctBackspace {
                    if backspacePack != "Follow Keyboard" { folder = backspacePack }
                    gain *= backspaceLevel
                }
            default: key = "default"
            }
        case .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp:
            guard mouse else { return false }
            folder = "Mouse"
            gain = mouseLevel
            switch mouseStyle {
            case "Soft":
                rate = 1.15
                gain *= 0.55
            case "Deep":
                rate = 0.75
                gain *= 0.9
            default: break
            }
            key = (event.type == .leftMouseDown || event.type == .leftMouseUp) ? "left" : "right"
            phase = (event.type == .leftMouseDown || event.type == .rightMouseDown) ? "down" : "up"
        default: return false
        }
        guard let sounds = clips[folder],
            let players =
                (sounds[key] ?? sounds["del"].flatMap { _ in key == "backspace" ? sounds["del"] : nil }
                ?? sounds["default"])?[phase],
            !players.isEmpty
        else { return false }
        let adaptive = natural && folder != "Mouse"
        let choices = adaptive && players.count > 1 ? players.filter { ObjectIdentifier($0) != lastSample } : players
        guard let first = choices.randomElement() else { return false }
        // Each recording has a small pool so rapid input can overlap.
        let id = ObjectIdentifier(first)
        let pool = pools[id] ?? [first]
        let index = nextPlayer[id, default: 0] % pool.count
        nextPlayer[id] = index + 1
        let player = pool[index]
        if adaptive {
            lastSample = id
            ringing.removeAll { !$0.isPlaying || $0 === player }
            ringing.append(player)
        }
        player.stop()
        player.currentTime = 0
        player.rate = rate
        player.volume = isMuted ? 0 : min(1, max(0, volume * gain))
        return player.play()
    }

    func preview() {
        for (i, code) in [UInt16(0), 49, 51, 36].enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.18) { [weak self] in
                if let event = NSEvent.keyEvent(
                    with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: 0, context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false,
                    keyCode: code)
                {
                    self?.play(event)
                }
            }
        }
        if mouse {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                for type: NSEvent.EventType in [.leftMouseDown, .leftMouseUp] {
                    if let event = NSEvent.mouseEvent(
                        with: type, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                        windowNumber: 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)
                    {
                        self?.play(event)
                    }
                }
            }
        }
    }
    private var pools: [ObjectIdentifier: [AVAudioPlayer]] = [:]
}
