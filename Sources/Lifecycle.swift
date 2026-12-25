import Cocoa

extension Workspace {
    func applicationDidFinishLaunching(_ notification: Notification) {
        if dataDirectory == nil { carryOverWritingFromPreviousName() }
        buildWorkspace()
        window.center()
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(editor)
        app.activate(ignoringOtherApps: true)
        resize()
    }

    // Quits on failure. Carrying on would write new settings and an empty page,
    // and the next attempt would then keep those instead of the writer's own.
    private func carryOverWritingFromPreviousName() {
        do {
            try Migration.standard.run()
        } catch {
            let alert = NSAlert()
            alert.messageText = "Spillbook could not copy your writing"
            alert.informativeText =
                "Your pages are unchanged in their old folder. Spillbook will close and try again next time.\n\n"
                + error.localizedDescription
            alert.runModal()
            exit(1)
        }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        cursorNote.dismiss()
        return savePage() ? .terminateNow : .terminateCancel
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func windowShouldClose(_ sender: NSWindow) -> Bool { savePage() }
}
