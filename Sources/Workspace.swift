import AVFoundation
import Cocoa

final class Workspace: NSObject, NSApplicationDelegate, NSWindowDelegate, NSTextViewDelegate, NSTextFieldDelegate {
    let window = NSWindow(
        contentRect: NSMakeRect(0, 0, 1024, 700),
        styleMask: [.titled, .closable, .miniaturizable, .resizable],
        backing: .buffered, defer: false)
    let scroll = NSScrollView()
    let editor = Editor()
    let audio = KeySounds()
    let speech = AVSpeechSynthesizer()
    let titleField = ChapterTitle()
    let titleEditor = TitleEditor()
    let dividerField = NSTextField(labelWithString: "")
    let pages = NSPopUpButton(frame: .zero, pullsDown: false)
    let header = NSView()

    let drafts: URL
    let indexURL: URL

    var bodyFont = NSFont.systemFont(ofSize: 21)
    var titles: [String: String] = [:]
    var titlesAreProtected = false
    var failed = false
    var monitor: Any?
    var choices: [NSMenuItem] = []

    init(drafts: URL, indexURL: URL) {
        self.drafts = drafts
        self.indexURL = indexURL
        super.init()
    }
}
