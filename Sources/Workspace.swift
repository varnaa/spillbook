import AVFoundation
import Cocoa

// The one window of the app and everything in it. The other files add one job each.
final class Workspace: NSObject, NSApplicationDelegate, NSWindowDelegate, NSTextViewDelegate, NSTextFieldDelegate {
    let window = NSWindow(
        contentRect: NSMakeRect(0, 0, 1024, 700),
        styleMask: [.titled, .closable, .miniaturizable, .resizable],
        backing: .buffered, defer: false)
    let header = NSView()
    let pages = NSPopUpButton(frame: .zero, pullsDown: false)
    let sky = Sky()
    let scroll = NSScrollView()
    let editor = Editor()
    let titleField = ChapterTitle()
    let titleEditor = TitleEditor()
    let dividerField = NSTextField(labelWithString: "")
    let threadCue = ThreadCue()
    let cursorNote = CursorNote()
    let colourReader = ColourReader()
    let audio = KeySounds()
    let speech = AVSpeechSynthesizer()

    let drafts: URL
    let indexURL: URL

    var titles: [String: String] = [:]
    var titlesAreProtected = false
    var hasWarnedAboutSaving = false
    var bodyFont = NSFont.systemFont(ofSize: 21)
    var inputMonitor: Any?

    init(drafts: URL, indexURL: URL) {
        self.drafts = drafts
        self.indexURL = indexURL
        super.init()
    }
}
