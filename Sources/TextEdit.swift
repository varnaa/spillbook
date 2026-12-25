import Foundation

// One change the writer is about to make. Highlights, big first letters, the signature and a thread are saved as
// places in the text, so each change has to move them along. A saved place past the end of the text is damaged, and
// is dropped before anything is added to it.
final class TextEdit {
    private let text: NSString
    private let range: NSRange
    private let replacement: String
    private lazy var updatedText = text.replacingCharacters(in: range, with: replacement) as NSString

    init(text: String, range: NSRange, replacement: String) {
        self.text = text as NSString
        self.range = range
        self.replacement = replacement
    }

    private var start: Int { range.location }
    private var end: Int { NSMaxRange(range) }
    private var growth: Int { replacement.utf16.count - range.length }

    // A highlight keeps the part of its text that is still there, or goes away with the last of it.
    func moved(_ mark: Mark) -> Mark? {
        guard mark.end <= text.length else { return nil }
        if mark.end <= start { return mark }
        if mark.start >= end { return Mark(start: mark.start + growth, end: mark.end + growth, rgb: mark.rgb) }
        if mark.start < start {
            return Mark(start: mark.start, end: mark.end > end ? mark.end + growth : start, rgb: mark.rgb)
        }
        return mark.end > end ? Mark(start: end + growth, end: mark.end + growth, rgb: mark.rgb) : nil
    }

    // Where a styled paragraph starts after the change. Nil when its first letter was removed with the line before.
    func movedParagraph(_ paragraph: Int) -> Int? {
        guard (0...text.length).contains(paragraph) else { return nil }
        if range.length == 0 {
            let isPushedDown = paragraph > start || (paragraph == start && replacement.contains("\n"))
            return updatedText.paragraphStart(at: isPushedDown ? paragraph + growth : paragraph)
        }
        if paragraph >= end { return updatedText.paragraphStart(at: paragraph + growth) }
        if paragraph > start { return nil }
        if paragraph == start && replacement.isEmpty && text.substring(with: range).contains("\n") { return nil }
        return updatedText.paragraphStart(at: paragraph)
    }

    // A single place, such as where a thread was left. Text typed at the place itself goes after it.
    func moved(_ position: Int) -> Int {
        let position = min(max(0, position), text.length)
        guard start < position else { return position }
        let removed = min(end, position) - start
        return position - removed + replacement.utf16.count
    }
}

extension NSString {
    func paragraphStart(at position: Int) -> Int {
        let place = min(max(0, position), length)
        let isOnEmptyLastLine = place == length && (place == 0 || character(at: place - 1) == 10)
        return isOnEmptyLastLine ? place : paragraphRange(for: NSRange(location: place, length: 0)).location
    }
}
