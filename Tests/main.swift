import Cocoa

// The tests run unseen and unheard: no Dock icon, no window on screen, no sound.
// Settings and pages live in throwaway places.
setvbuf(stdout, nil, _IOLBF, 0)
// Finder lets an app hold 256 files open, a terminal many more. The tests get what the app gets.
var openFileLimit = rlimit(rlim_cur: 256, rlim_max: 256)
setrlimit(RLIMIT_NOFILE, &openFileLimit)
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
workspace.testFullScreen()
test("no window was shown") { expect(!workspace.window.isVisible && !workspace.colourReader.isVisible) }

prefs.removePersistentDomain(forName: suite)
try? FileManager.default.removeItem(at: folder)
print(failures == 0 ? "All tests passed" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
