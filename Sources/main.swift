import Cocoa

app.setActivationPolicy(.regular)
let workspace = Workspace(
    drafts: dataDirectory?.appendingPathComponent("Drafts")
        ?? applicationSupport.appendingPathComponent("Spillbook/Drafts"),
    indexURL: (dataDirectory ?? applicationSupport.appendingPathComponent("Spillbook"))
        .appendingPathComponent("Page titles.json"))
app.delegate = workspace
app.run()
