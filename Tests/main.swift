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
testTitles()
testTextEdits()
testTypingDynamics()

let workspace = Workspace(drafts: folder, indexURL: folder.appendingPathComponent("Page titles.json"))
workspace.audio.isMuted = true
app.delegate = workspace
workspace.buildWorkspace()
workspace.resize()
workspace.testWindow()
workspace.testPages()
workspace.testEditor()
workspace.testMenus()
workspace.testSounds()
workspace.testStyles()
workspace.testHighlights()
workspace.testWritingRoom()
workspace.testPlanets()
workspace.testStrayThoughts()
workspace.testColourMeanings()
test("no window was shown") { expect(!workspace.window.isVisible && !workspace.colourReader.isVisible) }

prefs.removePersistentDomain(forName: suite)
try? FileManager.default.removeItem(at: folder)
print(failures == 0 ? "All tests passed" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
