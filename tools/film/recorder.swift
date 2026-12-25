// Drives the real app from a script of steps and draws its window to files, for the films, clips and screenshots.
// make.sh compiles this with Sources/ in place of main.swift. Nothing is shown on screen or played.
//
//     SPILLBOOK_DATA_DIR=<empty folder> Spillbook steps.json <output folder> icon.png
import AVFoundation
import Cocoa

// Draws like the active window, but is never put on screen.
final class QuietWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
    override var canBecomeKey: Bool { true }
}

// MARK: What prepare.py puts in place of showing and playing

private var capturedMenu: NSMenu?
private var soundLog: [[String: Any]] = []
private var now = 0.0

func captureMenu(_ menu: NSMenu) { capturedMenu = menu }

func captureAlert(_ alert: NSAlert, _ completion: @escaping (NSApplication.ModalResponse) -> Void) {
    alert.icon = app.applicationIconImage
    alert.layout()
    alert.window.appearance = workspace.window.appearance
    draw(alert.window.contentView!.superview!, to: "sheet-\(alert.messageText).png", scale: 3)
}

func logSound(_ player: AVAudioPlayer, folder: String, key: String, phase: String) {
    soundLog.append([
        "t": now, "folder": folder, "file": player.url!.lastPathComponent, "rate": player.rate,
        "volume": player.volume, "key": key, "phase": phase,
    ])
}

// MARK: Pictures

private let writers = DispatchQueue(label: "pictures", attributes: .concurrent)
private let unfinished = DispatchGroup()
// Pictures are large. Waiting here keeps a long script from filling the memory with them.
private let freeWriters = DispatchSemaphore(value: 4)

func draw(_ view: NSView, to name: String, scale: Double) {
    let size = view.bounds.size
    let picture = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    picture.size = size
    view.displayIfNeeded()
    view.cacheDisplay(in: view.bounds, to: picture)
    freeWriters.wait()
    writers.async(group: unfinished) {
        try! picture.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(name))
        freeWriters.signal()
    }
}

// macOS draws menus outside the app, so this draws one from its real items: titles, fonts, pictures and ticks.
final class MenuDrawing: NSView {
    private let items: [NSMenuItem]
    private let openTitle: String
    private static let rowHeight = 24.0
    private static let edge = 6.0

    init(_ menu: NSMenu, openTitle: String) {
        items = menu.items
        self.openTitle = openTitle
        let widest = menu.items.map { Self.label($0, .black).size().width + ($0.image?.size.width ?? 0) }.max()!
        let height = Double(menu.items.count) * Self.rowHeight + 2 * Self.edge
        super.init(frame: NSRect(x: 0, y: 0, width: ceil(widest) + 66, height: height))
    }

    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.white.setFill()
        bounds.fill()
        for (index, item) in items.enumerated() {
            let y = Self.edge + Double(index) * Self.rowHeight
            let row = NSRect(x: Self.edge, y: y, width: bounds.width - 2 * Self.edge, height: Self.rowHeight)
            if item.isSeparatorItem { drawSeparator(in: row) } else { draw(item, in: row) }
        }
    }

    private func drawSeparator(in row: NSRect) {
        NSColor(rgb: 0xD5D6DA).setFill()
        NSRect(x: 14, y: row.midY, width: bounds.width - 28, height: 1).fill()
    }

    private func draw(_ item: NSMenuItem, in row: NSRect) {
        let isOpen = item.title == openTitle
        let ink = isOpen ? NSColor.white : NSColor(rgb: 0x1B1D22)
        if isOpen {
            NSColor(rgb: 0x2F6FEB).setFill()
            NSBezierPath(roundedRect: row, xRadius: 5, yRadius: 5).fill()
        }
        func put(_ text: NSAttributedString, at x: Double) {
            text.draw(at: NSPoint(x: x, y: row.minY + (row.height - text.size().height) / 2))
        }
        func symbol(_ character: String, _ font: NSFont) -> NSAttributedString {
            NSAttributedString(string: character, attributes: [.font: font, .foregroundColor: ink])
        }
        if item.state == .on { put(symbol("✓", .systemFont(ofSize: 13, weight: .semibold)), at: 12) }
        var x = 28.0
        if let image = item.image {
            image.draw(in: NSRect(x: x, y: row.minY + 5, width: image.size.width, height: image.size.height))
            x += image.size.width + 7
        }
        put(Self.label(item, ink), at: x)
        if item.submenu != nil { put(symbol("›", .systemFont(ofSize: 17)), at: bounds.width - 22) }
    }

    private static func label(_ item: NSMenuItem, _ ink: NSColor) -> NSAttributedString {
        let plain = NSAttributedString(string: item.title, attributes: [.font: NSFont.menuFont(ofSize: 14)])
        let label = NSMutableAttributedString(attributedString: item.attributedTitle ?? plain)
        label.addAttribute(.foregroundColor, value: ink, range: NSRange(location: 0, length: label.length))
        return label
    }
}

// MARK: Keys

private let keyCodes: [Character: UInt16] = [
    "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12, "w": 13, "e": 14,
    "r": 15, "y": 16, "t": 17, "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23, "9": 25, "7": 26, "-": 27, "8": 28,
    "0": 29, "o": 31, "u": 32, "i": 34, "p": 35, "\n": 36, "l": 37, "j": 38, "'": 39, ";": 41, ",": 43, "/": 44,
    "?": 44,
    "n": 45, "m": 46, ".": 47, " ": 49, "\u{8}": 51,
]

func keyEvent(_ character: Character, _ type: NSEvent.EventType, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
    let typed: String
    switch character {
    case "\n": typed = "\r"
    case "\u{8}": typed = "\u{7f}"
    default: typed = String(character)
    }
    // The first key must not count as typed right after the app started.
    let timestamp = 1000 + now
    return NSEvent.keyEvent(
        with: type, location: .zero, modifierFlags: character.isUppercase ? flags.union(.shift) : flags,
        timestamp: timestamp, windowNumber: workspace.window.windowNumber, context: nil, characters: typed,
        charactersIgnoringModifiers: typed, isARepeat: false,
        keyCode: keyCodes[Character(character.lowercased())] ?? 0)!
}

// MARK: Steps

struct Step {
    let values: [String: Any]

    var name: String { values["op"] as! String }
    var text: String { values["s"] as? String ?? "" }
    var isOn: Bool { values["on"] as! Bool }
    func number(_ key: String) -> Double? { (values[key] as? NSNumber)?.doubleValue }
    func string(_ key: String) -> String? { values[key] as? String }
}

final class Recorder {
    private var scale = 2.0
    private var states: [[String: Any]] = []
    // While this is on, every step leaves a picture.
    private var isFilming = false

    func run(_ step: Step) {
        now = step.number("t") ?? now
        if perform(step) && isFilming { snap() }
    }

    // True when the step may have changed how the window looks.
    private func perform(_ step: Step) -> Bool {
        let editor = workspace.editor
        let window = workspace.window
        switch step.name {
        // The camera
        case "scale":
            scale = step.number("v")!
            return false
        case "auto":
            if step.isOn && !isFilming { snap() }
            isFilming = step.isOn
            return false
        case "snap":
            snap(step.text)
            return false
        case "win":
            window.setContentSize(NSSize(width: step.number("w")!, height: step.number("h")!))
            window.contentView!.superview!.layoutSubtreeIfNeeded()
            workspace.resize()

        // The keyboard
        case "key":
            let event = keyEvent(step.text.first!, .keyDown)
            workspace.audio.play(event)
            window.firstResponder!.keyDown(with: event)
            // Return in the title goes on to the page.
            if step.text == "\n" { window.makeFirstResponder(editor) }
        case "up":
            workspace.audio.play(keyEvent(step.text.first!, .keyUp))
            return false
        case "soundkey":
            workspace.audio.play(keyEvent(step.text.first!, .keyDown, .command))
            return false
        case "text": editor.insertText(step.text, replacementRange: editor.selectedRange())

        // The page
        case "new":
            workspace.newPage()
            workspace.titles[workspace.currentID] = step.text
            workspace.saveTitles()
            workspace.refreshPages()
        case "open":
            let page = workspace.pages.itemArray.first { $0.title.hasPrefix(step.text) }!
            workspace.openPage(page.representedObject as! String)
        case "focus": window.makeFirstResponder(step.text == "title" ? workspace.titleField : editor)
        case "caret":
            let words = (editor.string as NSString).range(of: step.text)
            let isAfter = step.values["end"] != nil
            moveCursor(to: isAfter ? NSMaxRange(words) : words.location)
        case "end": moveCursor(to: editor.string.utf16.count)
        case "select": editor.setSelectedRange((editor.string as NSString).range(of: step.text))
        case "scrolltop": workspace.scroll.contentView.scroll(to: NSPoint(x: 0, y: step.number("v") ?? 0))
        case "header": workspace.setHeaderVisible(step.isOn)

        // Settings
        case "theme", "pack", "do", "noteopen": chooseFromMenuBar(step.text)
        case "size":
            prefs.set(Int(step.number("v")!), forKey: Setting.textSize)
            workspace.apply()
        case "center":
            prefs.set(step.isOn, forKey: Setting.typewriterScrolling)
            workspace.apply()
        case "style":
            let item = NSMenuItem()
            item.representedObject = StyleChoice(style: PageStyle(rawValue: step.string("k")!)!, value: step.text)
            workspace.selectPageStyle(item)
        case "initial": workspace.toggleInitial()

        // The slash menu
        case "pick": perform(openSlashMenu(step.string("in")).items.first { $0.title == step.text }!)
        case "tool":
            perform(openSlashMenu("Writing Room").items.first { $0.title == step.text }!)
            return false
        case "drawmenu":
            draw(
                MenuDrawing(openSlashMenu(step.string("in")), openTitle: step.string("open") ?? ""), to: step.text,
                scale: scale)
            return false
        case "menu":
            listSlashMenu()
            return false

        // Notes, colours and planets
        case "notekey":
            let field = window.firstResponder as! NSTextView
            field.insertText(step.text, replacementRange: field.selectedRange())
        case "noteclose": window.firstResponder!.doCommand(by: #selector(NSResponder.insertNewline(_:)))
        case "mark":
            let item = NSMenuItem()
            item.representedObject = colour(step)
            workspace.highlight(item)
        case "meaning":
            workspace.setMeaning(step.text, of: highlightColours.first { $0.name == step.string("ink") }!)
        case "ink":
            drawColourReader(
                colour(step), height: step.number("h") ?? 420, scale: step.number("v3") ?? scale, step.text)
            return false
        case "orbit":
            guard workspace.planet != nil else { fatalError("There is no planet to move") }
            // Reduce Motion on this Mac would hold it still, and this would wait for ever.
            workspace.sky.moves = true
            while abs(workspace.sky.progress - CGFloat(step.number("v")!)) > 0.005 { workspace.sky.advance() }
            waitForPlanet(1.2)
            return false
        default: fatalError("unknown step \(step.values)")
        }
        return true
    }

    private func moveCursor(to position: Int) {
        workspace.editor.setSelectedRange(NSRange(location: position, length: 0))
        workspace.editor.centerLine()
    }

    private func colour(_ step: Step) -> HighlightColour {
        let rgb = Int(step.number("v")!)
        return highlightColours.first { $0.rgb == rgb }!
    }

    private func perform(_ item: NSMenuItem) {
        app.sendAction(item.action!, to: item.target, from: item)
    }

    private func chooseFromMenuBar(_ title: String) {
        perform(app.mainMenu!.items.flatMap { $0.submenu!.items }.first { $0.title == title }!)
    }

    // Opens it with the real shortcut. A name gives one of its submenus.
    private func openSlashMenu(_ submenu: String? = nil) -> NSMenu {
        _ = workspace.editor.performKeyEquivalent(with: keyEvent("/", .keyDown, .command))
        guard let submenu else { return capturedMenu! }
        return capturedMenu!.items.first { $0.title == submenu }!.submenu!
    }

    private func listSlashMenu() {
        let list = openSlashMenu().items.map { item -> [String: Any] in
            let choices = item.submenu?.items.filter { !$0.isSeparatorItem }.map(\.title) ?? []
            return ["title": item.title, "choices": choices]
        }
        writeJSON(list, to: "menu.json")
    }

    private func drawColourReader(_ colour: HighlightColour, height: Double, scale: Double, _ name: String) {
        let reader = workspace.colourReader
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: height), styleMask: [.titled], backing: .buffered,
            defer: true)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .aqua)
        window.contentView = reader.scroll
        reader.fill(
            with: workspace.passages(in: colour), colour: NSColor(rgb: colour.rgb), pageTitle: workspace.sideTitle)
        reader.scroll.layoutSubtreeIfNeeded()
        draw(reader.scroll, to: name, scale: scale)
    }

    // The planet glides on the run loop, which stands still between steps.
    private func waitForPlanet(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func snap(_ name: String? = nil) {
        let file = name ?? String(format: "s%04d.png", states.count)
        waitForPlanet(0.017)
        draw(workspace.window.contentView!.superview!, to: file, scale: scale)
        states.append(["t": now, "file": file, "caret": caret(), "chars": workspace.editor.string.count])
    }

    // Left, top and height of the cursor in the picture. The drawing leaves it out, so render.py adds it.
    private func caret() -> [Double] {
        let window = workspace.window
        guard let text = window.firstResponder as? NSTextView else { return [] }
        if text === workspace.editor && text.selectedRange().length > 0 { return [] }
        let position = NSRange(location: text.selectedRange().location, length: 0)
        let place = window.convertFromScreen(text.firstRect(forCharacterRange: position, actualRange: nil))
        return [place.minX, window.frame.height - place.maxY, place.height]
    }

    func finish() {
        unfinished.wait()
        let size = workspace.window.frame.size
        writeJSON(["sounds": soundLog, "states": states, "w": size.width, "h": size.height], to: "log.json")
    }

    private func writeJSON(_ value: Any, to name: String) {
        let data = try! JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys])
        try! data.write(to: output.appendingPathComponent(name))
    }
}

// MARK: Running

app.setActivationPolicy(.prohibited)
UserDefaults.standard.register(defaults: ["ApplePersistenceIgnoreState": true])
guard let sandbox = dataDirectory else { fatalError("Set SPILLBOOK_DATA_DIR, so real pages are never touched") }

let script = URL(fileURLWithPath: CommandLine.arguments[1])
let output = URL(fileURLWithPath: CommandLine.arguments[2])
app.applicationIconImage = NSImage(contentsOfFile: CommandLine.arguments[3])
try! FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

let workspace = Workspace(
    drafts: sandbox.appendingPathComponent("Drafts"), indexURL: sandbox.appendingPathComponent("Page titles.json"))
workspace.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))

let recorder = Recorder()
let steps = try! JSONSerialization.jsonObject(with: Data(contentsOf: script)) as! [[String: Any]]
for step in steps { autoreleasepool { recorder.run(Step(values: step)) } }
recorder.finish()
exit(0)
