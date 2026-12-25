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

    // Keyboards without a recording for a key use the one for an ordinary key.
    func recordings(folder: String, key: String, phase: String) -> [Recording] {
        let sounds = folders[folder] ?? [:]
        let backspace = key == "backspace" ? sounds["del"] : nil
        return (sounds[key] ?? backspace ?? sounds["default"])?[phase] ?? []
    }
}

// One sound file. It has a few players, so that fast typing can overlap.
final class Recording {
    private let players: [AVAudioPlayer]
    private var next = 0

    init?(file: URL) {
        players = (0..<4).compactMap { _ in try? AVAudioPlayer(contentsOf: file) }
        guard !players.isEmpty else { return nil }
        for player in players {
            player.enableRate = true
            player.prepareToPlay()
        }
    }

    func nextPlayer() -> AVAudioPlayer {
        defer { next = (next + 1) % players.count }
        return players[next]
    }
}
