// Drives the real editor from a timed script and draws the window to files.
// make.sh compiles this with Sources/. Nothing is shown on screen or played.
import Cocoa
import AVFoundation

/// Behaves as the active window for drawing, but is never ordered on screen.
final class QuietWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
    override var canBecomeKey: Bool { true }
}
var soundLog: [[String:Any]] = []
var now = 0.0
var sheetHandler: ((NSAlert) -> Void)?
func logSound(_ e:NSEvent,_ folder:String,_ p:AVAudioPlayer,_ key:String,_ phase:String) {
    soundLog.append(["t":now,"folder":folder,"file":p.url!.lastPathComponent,"rate":p.rate,"volume":p.volume,"key":key,"phase":phase])
}
func captureAlert(_ alert:NSAlert,_ done:@escaping (NSApplication.ModalResponse)->Void) { sheetHandler?(alert) }

app.setActivationPolicy(.prohibited)
UserDefaults.standard.register(defaults:["ApplePersistenceIgnoreState":true])
let args = CommandLine.arguments
guard let sandbox = dataDirectory else { fatalError("Set SPILLBOOK_DATA_DIR, so real pages are never touched") }
let ops = try! JSONSerialization.jsonObject(with:Data(contentsOf:URL(fileURLWithPath:args[1]))) as! [[String:Any]]
let out = URL(fileURLWithPath:args[2])
try! FileManager.default.createDirectory(at:out,withIntermediateDirectories:true)
if args.count > 3, let icon = NSImage(contentsOfFile:args[3]) { app.applicationIconImage = icon }
let ws = Workspace(
    drafts: sandbox.appendingPathComponent("Drafts"),
    indexURL: sandbox.appendingPathComponent("Page titles.json"))
ws.applicationDidFinishLaunching(Notification(name:NSApplication.didFinishLaunchingNotification))
var scale = 2.0, count = 0, states: [[String:Any]] = [], auto = false
let writer = DispatchQueue(label:"png",attributes:.concurrent)
let gate = DispatchSemaphore(value:4), group = DispatchGroup()

func render(_ view:NSView,_ name:String) {
    let size = view.bounds.size
    let rep = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:Int(size.width*scale),pixelsHigh:Int(size.height*scale),bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    rep.size = size
    view.displayIfNeeded()
    view.cacheDisplay(in:view.bounds,to:rep)
    gate.wait(); group.enter()
    writer.async {
        try! rep.representation(using:.png,properties:[:])!.write(to:out.appendingPathComponent(name))
        gate.signal(); group.leave()
    }
}
func caret() -> [Double] {
    if ws.window.firstResponder !== ws.editor {
        guard let f = ws.window.firstResponder as? NSTextView else { return [] }
        let r = ws.window.convertFromScreen(f.firstRect(forCharacterRange:NSRange(location:f.selectedRange().location,length:0),actualRange:nil))
        return [r.minX,Double(ws.window.frame.height)-r.maxY,r.height]
    }
    if ws.editor.selectedRange().length > 0 { return [] }
    let r = ws.window.convertFromScreen(ws.editor.firstRect(forCharacterRange:NSRange(location:ws.editor.selectedRange().location,length:0),actualRange:nil))
    return [r.minX,Double(ws.window.frame.height)-r.maxY,r.height]
}
func snap(_ name:String? = nil) {
    let file = name ?? String(format:"s%04d.png",count)
    count += 1
    render(ws.window.contentView!.superview!,file)
    let i = prefs.integer(forKey:"theme")
    states.append(["t":now,"file":file,"theme":i,"ink":themes[i].2,"bg":themes[i].1,"pack":ws.audio.pack,"caret":caret(),"chars":ws.editor.string.count])
}
let codes: [Character:UInt16] = ["a":0,"s":1,"d":2,"f":3,"h":4,"g":5,"z":6,"x":7,"c":8,"v":9,"b":11,"q":12,"w":13,"e":14,"r":15,"y":16,"t":17,"1":18,"2":19,"3":20,"4":21,"6":22,"5":23,"9":25,"7":26,"-":27,"8":28,"0":29,"o":31,"u":32,"i":34,"p":35,"l":37,"j":38,"'":39,";":41,",":43,"/":44,"n":45,"m":46,".":47," ":49,"\n":36,"\u{8}":51,"?":44]
func event(_ c:Character,_ type:NSEvent.EventType,_ flags:NSEvent.ModifierFlags = []) -> NSEvent {
    let lower = Character(c.lowercased())
    let s = c == "\n" ? "\r" : c == "\u{8}" ? "\u{7f}" : String(c)
    return NSEvent.keyEvent(with:type,location:.zero,modifierFlags:flags.union(c.isUppercase ? .shift : []),timestamp:1000+now,windowNumber:ws.window.windowNumber,context:nil,characters:s,charactersIgnoringModifiers:s,isARepeat:false,keyCode:codes[lower] ?? 0)!
}
func menuItem(_ title:String) -> NSMenuItem { ws.choices.first { $0.title == title && $0.representedObject == nil }! }

sheetHandler = { alert in
    if args.count > 3 { alert.icon = NSImage(contentsOfFile:args[3]) }
    alert.layout()
    alert.window.appearance = ws.window.appearance
    let keep = scale; scale = 3
    render(alert.window.contentView!.superview!,"sheet-\(alert.messageText).png"); scale = keep
}
for op in ops { autoreleasepool {
    now = op["t"] as? Double ?? now
    let s = op["s"] as? String ?? ""
    switch op["op"] as! String {
    case "auto": if op["on"] as! Bool, !auto { snap() }; auto = op["on"] as! Bool; return
    case "scale": scale = op["v"] as! Double; return
    case "win":
        ws.window.setContentSize(NSSize(width:op["w"] as! Double,height:op["h"] as! Double))
        ws.window.contentView!.superview!.layoutSubtreeIfNeeded(); ws.resize()
    case "key":
        let e = event(s.first!,.keyDown)
        ws.audio.play(e)
        ws.window.firstResponder!.keyDown(with:e)
        if s == "\n", ws.window.firstResponder !== ws.editor { ws.window.makeFirstResponder(ws.editor) }
    case "soundkey": ws.audio.play(event(s.first!,.keyDown,.command)); return
    case "up": ws.audio.play(event(s.first!,.keyUp)); return
    case "theme","pack": ws.command(menuItem(s))
    case "size": prefs.set(op["v"] as! Int,forKey:"size"); ws.apply()
    case "center": prefs.set(op["on"] as! Bool,forKey:"center"); ws.apply()
    case "new": ws.newPage(); ws.titles[ws.currentID] = s; ws.persistTitles(); ws.refreshPages()
    case "text": ws.editor.insertText(s,replacementRange:ws.editor.selectedRange())
    case "focus": ws.window.makeFirstResponder(s == "title" ? ws.titleField : ws.editor)
    case "caret":
        let p = (ws.editor.string as NSString).range(of:s); ws.editor.setSelectedRange(NSRange(location:p.location + (op["end"] == nil ? 0 : p.length),length:0)); ws.editor.centerLine()
    case "end": ws.editor.setSelectedRange(NSRange(location:(ws.editor.string as NSString).length,length:0)); ws.editor.centerLine()
    case "select": ws.editor.setSelectedRange((ws.editor.string as NSString).range(of:s))
    case "mark": let m = NSMenuItem(); m.tag = op["v"] as! Int; ws.highlight(m)
    case "style": let m = NSMenuItem(); m.representedObject = [op["k"] as! String,s]; ws.selectPageStyle(m)
    case "initial": ws.toggleInitial()
    case "header": ws.setHeaderVisible(op["on"] as! Bool)
    case "scrolltop": ws.scroll.contentView.scroll(to:NSPoint(x:0,y:op["v"] as? Double ?? 0))
    case "tool": let m = NSMenuItem(title:s,action:nil,keyEquivalent:""); ws.writingTool(m); return
    case "snap": snap(s); return
    case "savemd": try! ws.editor.string.write(to:out.appendingPathComponent("page.md"),atomically:true,encoding:.utf8); return
    default: fatalError("unknown op \(op)")
    }
    if auto { snap() }
} }
group.wait()
let info: [String:Any] = ["sounds":soundLog,"states":states,"w":ws.window.frame.width,"h":ws.window.frame.height]
try! JSONSerialization.data(withJSONObject:info,options:[.prettyPrinted,.sortedKeys]).write(to:out.appendingPathComponent("log.json"))
exit(0)
