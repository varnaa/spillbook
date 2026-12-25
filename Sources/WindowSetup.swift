import Cocoa

extension Workspace {
    // Builds the window and opens the last page, without putting anything on screen.
    func buildWorkspace() {
        Setting.registerDefaults()
        if !isPageID(prefs.string(forKey: Setting.openPage) ?? "") { startNewID() }
        buildMenuBar()
        setUpWindow()
        setUpHeader()
        setUpEditor()
        setUpThreadCue()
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
        sky.frame = root.bounds
        sky.autoresizingMask = [.width, .height]
        root.addSubview(sky)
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
        editor.makeSlashMenu = { [weak self] in self?.makeSlashMenu() }
        editor.isAutomaticQuoteSubstitutionEnabled = false
        editor.isAutomaticDashSubstitutionEnabled = false
        editor.isVerticallyResizable = true
        editor.isHorizontallyResizable = false
        editor.autoresizingMask = [.width]
        editor.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        editor.textContainer?.widthTracksTextView = true
        editor.delegate = self
        scroll.documentView = editor
        NotificationCenter.default.addObserver(
            self, selector: #selector(dimSkyBehindText), name: NSView.boundsDidChangeNotification,
            object: scroll.contentView)
        editor.addSubview(titleField)
        dividerField.alignment = .center
        dividerField.font = .systemFont(ofSize: 15)
        editor.addSubview(dividerField)
    }

    private func setUpThreadCue() {
        let root = window.contentView!
        root.addSubview(threadCue)
        NSLayoutConstraint.activate([
            threadCue.centerXAnchor.constraint(equalTo: root.centerXAnchor),
            threadCue.widthAnchor.constraint(lessThanOrEqualTo: root.widthAnchor, constant: -40),
            threadCue.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -24),
        ])
    }

    private func openLastPage() {
        loadTitles()
        do {
            try FileManager.default.createDirectory(at: drafts, withIntermediateDirectories: true)
            let last = file(ofPage: currentID)
            let isSaved = FileManager.default.fileExists(atPath: last.path)
            show(isSaved ? try String(contentsOf: last, encoding: .utf8) : "")
        } catch {
            // The page that cannot be read is left as it is, and writing goes on in a new one.
            startNewID()
            show("")
            NSAlert(error: error).runModal()
        }
        // Saving an old page here would move it to the top of the list just for being opened.
        if !FileManager.default.fileExists(atPath: file(ofPage: currentID).path) { savePage() }
        refreshPages()
        pickUpThread()
    }

    private func watchInput() {
        window.acceptsMouseMovedEvents = true
        inputMonitor = NSEvent.addLocalMonitorForEvents(matching: [
            .mouseMoved, .keyDown, .keyUp, .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp,
        ]) { [weak self] event in
            if let self, event.window === self.window { self.react(to: event) }
            return event
        }
    }

    private func react(to event: NSEvent) {
        guard event.type == .mouseMoved else {
            audio.play(event)
            return
        }
        let point = header.convert(event.locationInWindow, from: nil)
        if header.bounds.contains(point) { setHeaderVisible(true) }
    }
}
