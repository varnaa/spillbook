import Cocoa

extension Workspace {
    // AppKit skips a delegate method without complaint if it cannot see it.
    func testDelegateMethods() {
        for name in [
            "applicationDidFinishLaunching:", "applicationShouldTerminate:",
            "applicationShouldTerminateAfterLastWindowClosed:", "windowShouldClose:",
            "windowDidResize:", "windowWillReturnFieldEditor:toObject:", "textDidChange:",
            "textViewDidChangeSelection:", "textView:shouldChangeTextInRange:replacementString:",
            "controlTextDidChange:",
        ] {
            precondition(responds(to: NSSelectorFromString(name)), "Unreachable delegate method \(name)")
        }
        print("PASS delegate methods reachable")
    }
}
