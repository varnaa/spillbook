import Cocoa

func testTypingDynamics() {
    test("fast typing gets softer in small steps and slow typing brings it back") {
        var dynamics = TypingDynamics()
        var time = 1.0
        let slow = dynamics.gain(at: time, down: true, repeated: false)
        var last = slow
        for _ in 0..<10 {
            time += 0.07
            let next = dynamics.gain(at: time, down: true, repeated: false)
            expect(next < last && next > last * 0.75, "jumped from \(last) to \(next)")
            last = next
        }
        expect(last < slow * 0.4, "still loud after ten fast keys")
        time += 0.2
        expect(dynamics.gain(at: time, down: true, repeated: false) < last * 1.5, "jumped back between two words")
        expect(dynamics.gain(at: time + 6, down: true, repeated: false) > slow * 0.98, "did not come back")
    }

    test("a key that is held down sounds once") {
        var dynamics = TypingDynamics()
        expectEqual(dynamics.gain(at: 1, down: true, repeated: true), 0)
    }
}

extension Workspace {
    func testSounds() {
        test("every recording that comes with the app is loaded") {
            let root = Bundle.main.resourceURL!.appendingPathComponent("Sounds")
            let library = SoundLibrary(root: root)
            for folder in packs + ["Mouse"] {
                let data = try Data(contentsOf: root.appendingPathComponent("\(folder)/config.json"))
                let config = try JSONSerialization.jsonObject(with: data) as! [String: Any]
                for (key, phases) in config["sounds"] as! [String: [String: [String]]] {
                    for (phase, files) in phases {
                        let loaded = library.recordings(folder: folder, key: key, phase: phase).count
                        expectEqual(loaded, files.count, "\(folder), \(key) \(phase)")
                    }
                }
            }
        }

        test("the sounds leave the app room to open other files") {
            let open = (0..<Int32(openFileLimit.rlim_cur)).filter { fcntl($0, F_GETFD) != -1 }.count
            expect(open < 64, "\(open) files are open")
        }

        test("every keyboard has a sound for letters, space, Return and backspace") {
            for pack in packs {
                audio.pack = pack
                for code: UInt16 in [0, 49, 36, 51] {
                    expect(audio.play(keyDown("a", code: code)), "\(pack), key \(code)")
                }
            }
        }

        test("both mouse buttons sound, and can be switched off") {
            let clicks: [NSEvent.EventType] = [.leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp]
            expect(clicks.allSatisfy { audio.play(mouseEvent($0)) })
            audio.mouseClicks = false
            expect(!clicks.contains { audio.play(mouseEvent($0)) })
            audio.mouseClicks = true
        }

        test("only full stops and Return leaves the letters silent") {
            audio.onlyStops = true
            expect(!audio.play(keyDown("a")) && !audio.play(keyDown(" ", code: 49)))
            expect([".", "!", "?"].allSatisfy { audio.play(keyDown($0, code: 47)) })
            expect(audio.play(keyDown("\r", code: 36)))
            audio.onlyStops = false
            expect(audio.play(keyDown("a")))
        }
    }
}
