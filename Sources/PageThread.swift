import Cocoa

// A short cue left at the cursor. When the page is opened again the cursor is back there and the cue is showing.
// The first key puts it away.
struct PageThread {
    let cue: String
    let position: Int
}

extension Workspace {
    var thread: PageThread? {
        get {
            guard let saved: [String: Any] = prefs.entry(currentID, in: Setting.threads),
                let cue = saved["cue"] as? String, let position = saved["position"] as? Int
            else { return nil }
            return PageThread(cue: cue, position: position)
        }
        set {
            let saved: [String: Any]? = newValue.map { ["cue": $0.cue, "position": $0.position] }
            prefs.setEntry(saved, currentID, in: Setting.threads)
        }
    }

    @objc func leaveThread() {
        let position = editor.selectedRange().location
        openNote("What were you about to say?") { [weak self] in
            self?.thread = PageThread(cue: $0, position: position)
            self?.threadCue.hide()
        }
    }

    func pickUpThread() {
        guard let thread else {
            threadCue.hide()
            return
        }
        editor.goTo(thread.position)
        threadCue.show(thread.cue)
    }

    // Until the page is opened again, the thread moves along with the text around it.
    func followThread(with edit: TextEdit) {
        guard let thread else { return }
        if threadCue.isHidden {
            self.thread = PageThread(cue: thread.cue, position: edit.moved(thread.position))
        } else {
            self.thread = nil
            threadCue.hide()
        }
    }
}

// The cue itself, on a plate at the bottom of the window so it can be read over a planet.
final class ThreadCue: NSView {
    private let label = NSTextField(labelWithString: "")

    var text: String { label.stringValue }

    init() {
        super.init(frame: .zero)
        isHidden = true
        wantsLayer = true
        layer?.cornerRadius = 8
        translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = NSFont(name: "Baskerville-Italic", size: 20) ?? .systemFont(ofSize: 18)
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -18),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -9),
        ])
    }

    required init?(coder: NSCoder) { nil }

    func setColours(ink: NSColor, paper: NSColor) {
        layer?.backgroundColor = ink.cgColor
        label.textColor = paper
    }

    func show(_ cue: String) {
        label.stringValue = cue
        isHidden = false
    }

    func hide() { isHidden = true }
}
