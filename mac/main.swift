// TeslaCam PH — native macOS shell around the viewer page (WKWebView).
// Build with ./build.sh (needs Xcode Command Line Tools: xcode-select --install)

import Cocoa
import WebKit

final class AppDelegate: NSObject, NSApplicationDelegate, WKUIDelegate, WKNavigationDelegate, WKScriptMessageHandlerWithReply {
    var window: NSWindow!
    var webView: WKWebView!
    /// Folder the person picked with "Open folder" — deletes are only allowed inside it.
    var pickedRoot: URL?

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()

        let config = WKWebViewConfiguration()
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "teslacam")
        if #available(macOS 12.3, *) {
            config.preferences.isElementFullscreenEnabled = true
        }

        webView = WKWebView(frame: .zero, configuration: config)
        webView.uiDelegate = self
        webView.navigationDelegate = self
        webView.allowsMagnification = false
        // Name the app to map servers: OpenStreetMap serves apps that identify themselves (pages from a file send no Referer)
        webView.customUserAgent = "TeslaCamPH/1.24 (Macintosh; macOS app; +https://github.com/jerometan1/teslacam-ph)"

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1400, height: 900),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "TeslaCam PH"
        window.minSize = NSSize(width: 720, height: 480)
        window.backgroundColor = NSColor.windowBackgroundColor
        window.contentView = webView
        window.center()
        window.setFrameAutosaveName("TeslaCamPHMain")
        window.collectionBehavior = [.fullScreenPrimary]
        window.makeKeyAndOrderFront(nil)

        if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    // Native Open panel for <input type="file"> and <input webkitdirectory>
    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = parameters.allowsDirectories
        panel.canChooseFiles = !parameters.allowsDirectories
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.prompt = "Open"
        panel.message = parameters.allowsDirectories
            ? "Choose the TeslaCam folder on your USB drive"
            : "Choose TeslaCam clip files"
        if let volumes = URL(string: "file:///Volumes/") {
            panel.directoryURL = volumes
        }
        panel.beginSheetModal(for: window) { response in
            if response == .OK && parameters.allowsDirectories {
                self.pickedRoot = panel.urls.first
            }
            completionHandler(response == .OK ? panel.urls : nil)
        }
    }

    // Requests from the page (paths are relative to the parent of the picked folder, as in webkitRelativePath):
    //   {action:"delete", paths:[...], permanent:Bool}  -> {deleted, failed:[...]}
    //   {action:"copy", items:[{paths:[...], name?:String}]} -> asks for a destination, {copied, failed, dest} or {cancelled:true}
    //   {action:"disk"} -> {total, free} for the drive holding the picked folder
    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        guard let body = message.body as? [String: Any], let action = body["action"] as? String else {
            replyHandler(nil, "Unknown request")
            return
        }
        // Save a file the page made (e.g. a snapshot): {action:"saveFile", name, b64} -> {saved, path} or {saved:false}
        if action == "saveFile" {
            guard let name = body["name"] as? String, let b64 = body["b64"] as? String,
                  let data = Data(base64Encoded: b64) else {
                replyHandler(nil, "Bad file")
                return
            }
            let panel = NSSavePanel()
            panel.nameFieldStringValue = name
            panel.canCreateDirectories = true
            panel.directoryURL = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first
            panel.beginSheetModal(for: window) { response in
                guard response == .OK, let url = panel.url else {
                    let reply: [String: Any] = ["saved": false]
                    replyHandler(reply, nil)
                    return
                }
                do {
                    try data.write(to: url)
                    let reply: [String: Any] = ["saved": true, "path": url.path]
                    replyHandler(reply, nil)
                } catch {
                    replyHandler(nil, "Couldn't save: \(error.localizedDescription)")
                }
            }
            return
        }
        guard let root = pickedRoot else {
            replyHandler(nil, "Open the TeslaCam folder with Open folder first.")
            return
        }
        switch action {
        case "disk":
            let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityKey]
            if let v = try? root.resourceValues(forKeys: keys) {
                let reply: [String: Any] = ["total": v.volumeTotalCapacity ?? 0, "free": v.volumeAvailableCapacity ?? 0]
                replyHandler(reply, nil)
            } else {
                replyHandler(nil, nil)
            }

        case "delete":
            let permanent = (body["permanent"] as? Bool) ?? false
            let paths = (body["paths"] as? [String]) ?? []
            var deleted = 0
            var failed: [String] = []
            for rel in paths {
                guard let url = AppDelegate.resolve(rel, root: root) else { failed.append(rel); continue }
                do {
                    if permanent {
                        try FileManager.default.removeItem(at: url)
                    } else {
                        try FileManager.default.trashItem(at: url, resultingItemURL: nil)
                    }
                    deleted += 1
                } catch {
                    failed.append(rel)
                }
            }
            let reply: [String: Any] = ["deleted": deleted, "failed": failed]
            replyHandler(reply, nil)

        case "copy":
            let items = (body["items"] as? [[String: Any]]) ?? []
            let panel = NSOpenPanel()
            panel.canChooseDirectories = true
            panel.canChooseFiles = false
            panel.canCreateDirectories = true
            panel.allowsMultipleSelection = false
            panel.prompt = "Copy Here"
            panel.message = "Choose a folder on your Mac for the clips"
            panel.directoryURL = FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask).first
            panel.beginSheetModal(for: window) { response in
                guard response == .OK, let dest = panel.url else {
                    let reply: [String: Any] = ["cancelled": true]
                    replyHandler(reply, nil)
                    return
                }
                DispatchQueue.global(qos: .userInitiated).async {
                    let fm = FileManager.default
                    var copied = 0
                    var failed: [String] = []
                    for item in items {
                        let paths = (item["paths"] as? [String]) ?? []
                        var target = dest
                        if let name = item["name"] as? String, !name.isEmpty {
                            let safe = name.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
                            target = AppDelegate.unique(dest.appendingPathComponent(safe))
                            try? fm.createDirectory(at: target, withIntermediateDirectories: true)
                        }
                        let keepPath = (item["keepPath"] as? Bool) ?? false
                        for rel in paths {
                            guard let src = AppDelegate.resolve(rel, root: root) else { failed.append(rel); continue }
                            // keepPath: recreate Tesla's layout (TeslaCam/SentryClips/<event>/...) under the destination
                            let placed = keepPath ? dest.appendingPathComponent(rel) : target.appendingPathComponent(src.lastPathComponent)
                            if keepPath { try? fm.createDirectory(at: placed.deletingLastPathComponent(), withIntermediateDirectories: true) }
                            let to = AppDelegate.unique(placed)
                            do { try fm.copyItem(at: src, to: to); copied += 1 } catch { failed.append(rel) }
                        }
                    }
                    let destPath = dest.path
                    DispatchQueue.main.async {
                        let reply: [String: Any] = ["copied": copied, "failed": failed, "dest": destPath]
                        replyHandler(reply, nil)
                    }
                }
            }

        case "move":
            // Copy each item into the chosen folder (keeping Tesla's layout), check it, then remove the original.
            // verify: also compare the full contents, not only sizes and file counts (on unless the page says otherwise)
            let verify = (body["verify"] as? Bool) ?? true
            let items = (body["items"] as? [[String: Any]]) ?? []
            let panel = NSOpenPanel()
            panel.canChooseDirectories = true
            panel.canChooseFiles = false
            panel.canCreateDirectories = true
            panel.allowsMultipleSelection = false
            panel.prompt = "Move Here"
            panel.message = "Choose where to move the clips, for example a folder on your NAS"
            panel.beginSheetModal(for: window) { response in
                guard response == .OK, let dest = panel.url else {
                    let reply: [String: Any] = ["cancelled": true]
                    replyHandler(reply, nil)
                    return
                }
                DispatchQueue.global(qos: .userInitiated).async {
                    let fm = FileManager.default
                    var moved: [String] = []
                    var failed: [String] = []
                    for item in items {
                        for rel in (item["paths"] as? [String]) ?? [] {
                            guard let src = AppDelegate.resolve(rel, root: root) else { failed.append(rel); continue }
                            let placed = dest.appendingPathComponent(rel)
                            // Already there (or the destination is inside the event itself): leave it alone
                            let destPath = dest.standardizedFileURL.path
                            if placed.standardizedFileURL.path == src.path || destPath == src.path || destPath.hasPrefix(src.path + "/") {
                                failed.append(rel)
                                continue
                            }
                            try? fm.createDirectory(at: placed.deletingLastPathComponent(), withIntermediateDirectories: true)
                            let to = AppDelegate.unique(placed)
                            do {
                                try fm.copyItem(at: src, to: to)
                                let a = AppDelegate.measure(src)
                                let b = AppDelegate.measure(to)
                                guard a.bytes >= 0, a.bytes == b.bytes, a.files == b.files,
                                      !verify || AppDelegate.sameContents(src, to) else {
                                    // `to` is a new name made just above, so this only removes our own bad copy
                                    try? fm.removeItem(at: to)
                                    failed.append(rel)
                                    continue
                                }
                                try fm.removeItem(at: src)
                                moved.append(rel)
                            } catch {
                                failed.append(rel)
                            }
                        }
                    }
                    let destPath = dest.path
                    DispatchQueue.main.async {
                        let reply: [String: Any] = ["moved": moved, "failed": failed, "dest": destPath]
                        replyHandler(reply, nil)
                    }
                }
            }

        default:
            replyHandler(nil, "Unknown request")
        }
    }

    /// Turns a page-relative path into a file URL, refusing anything outside the picked folder.
    static func resolve(_ rel: String, root: URL) -> URL? {
        if rel.contains("..") { return nil }
        let base = root.deletingLastPathComponent().standardizedFileURL
        let url = base.appendingPathComponent(rel).standardizedFileURL
        let rootPath = root.standardizedFileURL.path
        return url.path.hasPrefix(rootPath + "/") ? url : nil
    }

    /// Total bytes and file count of a file or folder (ignores macOS "._" helper files some drives get).
    static func measure(_ url: URL) -> (bytes: Int64, files: Int) {
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else { return (-1, -1) }
        if !isDir.boolValue {
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? -1
            return (Int64(size), 1)
        }
        var bytes: Int64 = 0
        var files = 0
        let keys: [URLResourceKey] = [.fileSizeKey, .isRegularFileKey]
        if let en = FileManager.default.enumerator(at: url, includingPropertiesForKeys: keys) {
            for case let f as URL in en {
                if f.lastPathComponent.hasPrefix("._") || f.lastPathComponent == ".DS_Store" { continue }
                let v = try? f.resourceValues(forKeys: Set(keys))
                if v?.isRegularFile == true {
                    bytes += Int64(v?.fileSize ?? 0)
                    files += 1
                }
            }
        }
        return (bytes, files)
    }

    /// True only when every file in `copy` has exactly the same contents as in `original`.
    static func sameContents(_ original: URL, _ copy: URL) -> Bool {
        func sameFile(_ x: URL, _ y: URL) -> Bool {
            return autoreleasepool { () -> Bool in
                guard let a = try? Data(contentsOf: x, options: .uncached),
                      let b = try? Data(contentsOf: y, options: .uncached) else { return false }
                return a == b
            }
        }
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: original.path, isDirectory: &isDir) else { return false }
        if !isDir.boolValue { return sameFile(original, copy) }
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: original.path) else { return false }
        for name in names {
            if name.hasPrefix("._") || name == ".DS_Store" { continue }
            if !sameContents(original.appendingPathComponent(name), copy.appendingPathComponent(name)) { return false }
        }
        return true
    }

    /// Adds " 2", " 3"… so a copy never overwrites an existing file or folder.
    static func unique(_ url: URL) -> URL {
        let fm = FileManager.default
        if !fm.fileExists(atPath: url.path) { return url }
        let dir = url.deletingLastPathComponent()
        let ext = url.pathExtension
        let stem = ext.isEmpty ? url.lastPathComponent : url.deletingPathExtension().lastPathComponent
        var n = 2
        while true {
            let name = ext.isEmpty ? "\(stem) \(n)" : "\(stem) \(n).\(ext)"
            let candidate = dir.appendingPathComponent(name)
            if !fm.fileExists(atPath: candidate.path) { return candidate }
            n += 1
        }
    }

    // Open web links (e.g. the Google Maps location link) in the default browser
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let url = navigationAction.request.url,
           let scheme = url.scheme,
           scheme == "http" || scheme == "https" {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            NSWorkspace.shared.open(url)
        }
        return nil
    }

    private func buildMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About TeslaCam PH",
                        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Hide TeslaCam PH",
                        action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Quit TeslaCam PH",
                        action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu

        let fileItem = NSMenuItem()
        main.addItem(fileItem)
        let fileMenu = NSMenu(title: "File")
        fileMenu.addItem(withTitle: "Close Window",
                         action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        fileItem.submenu = fileMenu

        let editItem = NSMenuItem()
        main.addItem(editItem)
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu

        let viewItem = NSMenuItem()
        main.addItem(viewItem)
        let viewMenu = NSMenu(title: "View")
        let fullScreen = NSMenuItem(title: "Enter Full Screen",
                                    action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fullScreen.keyEquivalentModifierMask = [.command, .control]
        viewMenu.addItem(fullScreen)
        viewItem.submenu = viewMenu

        let windowItem = NSMenuItem()
        main.addItem(windowItem)
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Minimize",
                           action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowItem.submenu = windowMenu
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = main
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
