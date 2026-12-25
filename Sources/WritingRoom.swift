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

private let smallWords: Set<String> = [
    "the", "and", "that", "with", "this", "from", "have", "were", "will", "they", "their", "there", "then", "than",
    "when", "what", "your", "into", "just", "about", "would", "could", "should", "been", "only", "also", "some", "more",
    "very", "each", "such", "them", "was", "are", "for", "but", "not", "you", "his", "her", "its", "she", "him", "our",
    "out",
]

extension Workspace {
    // Words used more than once, most used first, leaving out the small words every text is full of.
    func echoes(_ text: String) -> [(word: String, count: Int)] {
        let words = text.lowercased().components(separatedBy: CharacterSet.letters.inverted)
        var counts: [String: Int] = [:]
        for word in words where word.count >= 3 && !smallWords.contains(word) { counts[word, default: 0] += 1 }
        return counts.filter { $0.value > 1 }
            .map { (word: $0.key, count: $0.value) }
            .sorted { $0.count == $1.count ? $0.word < $1.word : $0.count > $1.count }
    }

    // The number of words in each of the last eight sentences.
    func rhythm(_ text: String) -> [Int] {
        let sentences = text.components(separatedBy: CharacterSet(charactersIn: ".!?"))
        let lengths = sentences.map { sentence in
            sentence.components(separatedBy: CharacterSet.letters.inverted).filter { !$0.isEmpty }.count
        }
        return lengths.filter { $0 > 0 }.suffix(8)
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

    @objc func showScenePrompt() {
        showWritingSheet("Scene Roulette", message: scenePrompts.randomElement()!, shuffle: true)
    }

    @objc func showEchoes() {
        let lines = echoes(editor.string).prefix(20).map { "\($0.word)  ·  \($0.count)" }
        showWritingSheet(
            "Echoes", message: lines.isEmpty ? "No repeated significant words yet." : lines.joined(separator: "\n"))
    }

    @objc func showRhythm() {
        let lines = rhythm(editor.string).map { "\($0)  " + String(repeating: "▰", count: min(40, $0)) }
        showWritingSheet("Rhythm", message: lines.isEmpty ? "No sentences yet." : lines.joined(separator: "\n"))
    }

    @objc func insertTimeCapsule() {
        window.makeFirstResponder(editor)
        editor.insertText(capsuleDate(Date()), replacementRange: editor.selectedRange())
    }

    @objc func readAloudOrStop() {
        if speech.isSpeaking {
            speech.stopSpeaking(at: .immediate)
        } else if !editor.string.isEmpty {
            speech.speak(AVSpeechUtterance(string: editor.string))
        }
    }
}
