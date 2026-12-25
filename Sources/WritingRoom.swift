import AVFoundation
import Cocoa

private let scenePrompts = [
    "Show attraction through one colour and one involuntary gesture. Never name the feeling.",
    "Let a familiar room feel strange through a single sound. Leave its source unseen.",
    "Write a farewell using only practical advice. Let one detail betray the speaker.",
    "Give a character a secret that changes how they handle an ordinary object.",
    "Make two people disagree about the weather while they discuss something else.",
    "Describe a moment of relief without using the words calm, safe or happy.",
]

extension Workspace {
    func echoes(_ text: String) -> [(String, Int)] {
        let ignored: Set<String> = [
            "the", "and", "that", "with", "this", "from", "have", "were", "will", "they", "their", "there", "then",
            "than", "when", "what", "your", "into", "just", "about", "would", "could", "should", "been", "only", "also",
            "some", "more", "very", "each", "such", "them", "was", "are", "for", "but", "not", "you", "his", "her",
            "its", "she", "him", "our", "out",
        ]
        let words = text.lowercased().components(separatedBy: CharacterSet.letters.inverted)
        var counts: [String: Int] = [:]
        for word in words where word.count >= 3 && !ignored.contains(word) { counts[word, default: 0] += 1 }
        return counts.filter { $0.value > 1 }.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .map { ($0.key, $0.value) }
    }

    func rhythm(_ text: String) -> [Int] {
        let sentences = text.components(separatedBy: CharacterSet(charactersIn: ".!?"))
        return sentences.map { $0.components(separatedBy: CharacterSet.letters.inverted).filter { !$0.isEmpty }.count }
            .filter { $0 > 0 }.suffix(8).map { $0 }
    }

    func capsuleDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    func showWritingSheet(_ title: String, message: String, shuffle: Bool = false) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        if shuffle { alert.addButton(withTitle: "Shuffle") }
        alert.addButton(withTitle: "Dismiss")
        alert.beginSheetModal(for: window) { [weak self] response in
            if shuffle && response == .alertFirstButtonReturn, let self {
                let next = scenePrompts.filter { $0 != message }.randomElement() ?? message
                self.showWritingSheet(title, message: next, shuffle: true)
            }
        }
    }

    @objc func writingTool(_ item: NSMenuItem) {
        switch item.title {
        case "Scene Roulette":
            showWritingSheet(item.title, message: scenePrompts.randomElement() ?? "", shuffle: true)
        case "Echoes":
            let lines = echoes(editor.string).prefix(20).map { "\($0.0)  ·  \($0.1)" }
            showWritingSheet(
                item.title,
                message: lines.isEmpty ? "No repeated significant words yet." : lines.joined(separator: "\n"))
        case "Rhythm":
            let counts = rhythm(editor.string)
            let lines = counts.map { "\($0)  " + String(repeating: "▰", count: min(40, $0)) }
            showWritingSheet(item.title, message: lines.isEmpty ? "No sentences yet." : lines.joined(separator: "\n"))
        case "Time Capsule":
            window.makeFirstResponder(editor)
            editor.insertText(capsuleDate(Date()), replacementRange: editor.selectedRange())
        case "Read Aloud / Stop":
            if speech.isSpeaking {
                speech.stopSpeaking(at: .immediate)
            } else if !editor.string.isEmpty {
                speech.speak(AVSpeechUtterance(string: editor.string))
            }
        default: break
        }
    }
}
