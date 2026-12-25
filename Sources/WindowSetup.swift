import Cocoa

extension Workspace {
    // Builds the window and opens the last page, without putting anything on screen.
    func buildWorkspace() {
        prefs.register(defaults: [
            "theme": 0, "size": 21, "center": true, "mouse": true, "volume": 50, "pack": packs[0],
            "autoCapitalize": false,
        ])
        if prefs.string(forKey: "draft") == nil { freshID() }
        audio.natural = !prefs.bool(forKey: "originalClicks")
        buildMenus()
        setUpWindow()
        setUpHeader()
        setUpEditor()
        openLastPage()
        watchInput()
    }

    private func setUpWindow() {
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 420, height: 320)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = "Spillbook"
        let root = NSView(frame: window.contentView!.bounds)
        window.contentView = root
        for view in [header, scroll] {
            view.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(view)
            view.leadingAnchor.constraint(equalTo: root.leadingAnchor).isActive = true
            view.trailingAnchor.constraint(equalTo: root.trailingAnchor).isActive = true
        }
    }

    private func setUpHeader() {
        let root = window.contentView!
        titleField.bodyEditor = editor
        titleField.focusRingType = .none
        titleField.placeholderString = "Page title"
        titleField.delegate = self
        titleField.target = self
        titleField.action = #selector(renamePage)
        pages.target = self
        pages.action = #selector(selectPage)
        let new = NSButton(title: "New Page", target: self, action: #selector(newPage))
        for view in [pages as NSView, new] {
            view.translatesAutoresizingMaskIntoConstraints = false
            header.addSubview(view)
            view.centerYAnchor.constraint(equalTo: header.centerYAnchor).isActive = true
        }
        NSLayoutConstraint.activate([
            header.heightAnchor.constraint(equalToConstant: 48),
            header.topAnchor.constraint(equalTo: root.topAnchor),
            scroll.topAnchor.constraint(equalTo: header.bottomAnchor),
            scroll.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            pages.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 12),
            pages.widthAnchor.constraint(equalTo: header.widthAnchor, multiplier: 0.22),
            new.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -12),
        ])
        titleField.cell?.wraps = false
        titleField.cell?.isScrollable = true
        titleField.lineBreakMode = .byTruncatingTail
        titleField.alignment = .center
        root.layoutSubtreeIfNeeded()
        titleField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        titleField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        titleField.isBordered = false
        titleField.drawsBackground = false
        titleField.font = NSFont(name: "Baskerville-Bold", size: 30) ?? .boldSystemFont(ofSize: 30)
        titleField.translatesAutoresizingMaskIntoConstraints = true
    }

    private func setUpEditor() {
        editor.frame = scroll.bounds
        editor.isRichText = false
        editor.allowsUndo = true
        editor.isContinuousSpellCheckingEnabled = false
        editor.isGrammarCheckingEnabled = false
        editor.isAutomaticSpellingCorrectionEnabled = true
        editor.appendStyleMenus = { [weak self] menu in self?.appendStyleMenus(to: menu) }
        editor.initialEnabled = { [weak self] in self?.initialEnabled ?? false }
        editor.toggleInitial = { [weak self] in self?.toggleInitial() }
        editor.insertBlock = { [weak self] block in
            guard let self else { return }
            let start = self.editor.selectedRange().location
            self.editor.insertText(block, replacementRange: self.editor.selectedRange())
            if block == "❝  Quote  ❞\n" {
                self.editor.setSelectedRange(NSRange(location: start + 3, length: 5))
            }
            self.window.makeFirstResponder(self.editor)
        }
        editor.isAutomaticQuoteSubstitutionEnabled = false
        editor.isAutomaticDashSubstitutionEnabled = false
        editor.isVerticallyResizable = true
        editor.isHorizontallyResizable = false
        editor.autoresizingMask = [.width]
        editor.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        editor.textContainer?.widthTracksTextView = true
        editor.delegate = self
        scroll.documentView = editor
        editor.addSubview(titleField)
        dividerField.alignment = .center
        dividerField.font = .systemFont(ofSize: 15)
        editor.addSubview(dividerField)
    }

    private func openLastPage() {
        do {
            try FileManager.default.createDirectory(at: drafts, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: draft.path) {
                editor.string = try String(contentsOf: draft, encoding: .utf8)
            }
        } catch {
            freshID()
            NSAlert(error: error).runModal()
        }
        loadTitles()
        if !FileManager.default.fileExists(atPath: draft.path) { backup() }
        refreshPages()
        editor.setSelectedRange(NSRange(location: (editor.string as NSString).length, length: 0))
        apply()
    }

    private func watchInput() {
        window.acceptsMouseMovedEvents = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: [
            .mouseMoved, .keyDown, .keyUp, .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp,
        ]) { [weak self] event in
            if let self, event.window === self.window {
                if event.type == .mouseMoved {
                    let point = self.header.convert(event.locationInWindow, from: nil)
                    if self.header.bounds.contains(point) { self.setHeaderVisible(true) }
                } else {
                    self.audio.play(event)
                }
            }
            return event
        }
    }
}
