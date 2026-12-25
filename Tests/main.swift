import Cocoa

// The tests run unseen and unheard: no Dock icon, no window on screen, no sound.
// Settings and pages live in throwaway places.
setvbuf(stdout, nil, _IOLBF, 0)
UserDefaults.standard.register(defaults: ["ApplePersistenceIgnoreState": true])
app.setActivationPolicy(.prohibited)

let suite = UUID().uuidString
prefs = UserDefaults(suiteName: suite)!
let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

testMigration()
testUnreadableTitleIndex()

let workspace = Workspace(drafts: folder, indexURL: folder.appendingPathComponent("Page titles.json"))
workspace.audio.isMuted = true
app.delegate = workspace
workspace.buildWorkspace()
workspace.resize()
workspace.testDelegateMethods()
workspace.testWorkspace()
precondition(!workspace.window.isVisible)

prefs.removePersistentDomain(forName: suite)
try? FileManager.default.removeItem(at: folder)
exit(0)
