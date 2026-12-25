import AVFoundation

// The recordings that come with the app: one folder for each keyboard and one for the mouse.
final class SoundLibrary {
    // Which recordings belong to each key, for the way down and the way up.
    private struct Config: Decodable {
        let sounds: [String: [String: [String]]]
    }

    private var folders: [String: [String: [String: [Recording]]]] = [:]

    init(root: URL) {
        let found = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        for folder in found {
            guard let data = try? Data(contentsOf: folder.appendingPathComponent("config.json")),
                let config = try? JSONDecoder().decode(Config.self, from: data)
            else { continue }
            folders[folder.lastPathComponent] = config.sounds.mapValues { phases in
                phases.mapValues { files in
                    files.compactMap { Recording(file: folder.appendingPathComponent($0)) }
                }
            }
        }
    }

    // Gets a keyboard ready before the first key. One recording at a time, so the window never waits for all of them.
    func warmUp(folder: String) {
        let recordings = (folders[folder] ?? [:]).values.flatMap { $0.values.joined() }
        for recording in recordings {
            DispatchQueue.main.async { recording.warmUp() }
        }
    }

    // Keyboards without a recording for a key use the one for an ordinary key.
    func recordings(folder: String, key: String, phase: String) -> [Recording] {
        let sounds = folders[folder] ?? [:]
        let backspace = key == "backspace" ? sounds["del"] : nil
        return (sounds[key] ?? backspace ?? sounds["default"])?[phase] ?? []
    }
}

// One sound, with up to four players so that fast typing can overlap. The players share one copy in memory:
// a player made from a file keeps it open, and an app started from Finder may only have 256 files open.
final class Recording {
    private let sound: Data
    private var players: [AVAudioPlayer] = []
    private var next = 0

    init?(file: URL) {
        guard let sound = try? Data(contentsOf: file) else { return nil }
        self.sound = sound
    }

    func warmUp() {
        if players.isEmpty, let player = makePlayer() { players.append(player) }
    }

    // Players are made when they are first needed. Making them all at once held up the launch for seconds.
    func nextPlayer() -> AVAudioPlayer? {
        if let idle = players.first(where: { !$0.isPlaying }) { return idle }
        if players.count < 4, let player = makePlayer() {
            players.append(player)
            return player
        }
        guard !players.isEmpty else { return nil }
        defer { next = (next + 1) % players.count }
        return players[next]
    }

    private func makePlayer() -> AVAudioPlayer? {
        let player = try? AVAudioPlayer(data: sound)
        player?.enableRate = true
        player?.prepareToPlay()
        return player
    }
}
