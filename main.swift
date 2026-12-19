import Cocoa
import Vision

final class CaptureApp: NSObject, NSApplicationDelegate {
    let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let folder = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0].appendingPathComponent("Screen Khan", isDirectory: true)
    var running: Process?
    var recent: URL?
    var recording = false
    var microphone = false

    func applicationDidFinishLaunching(_ note: Notification) {
        NSApp.setActivationPolicy(.accessory)
        status.button?.title = "▣ Screen Khan"
        refresh()
    }
    func refresh() {
        let menu = NSMenu()
        func item(_ title: String, _ action: Selector, _ key: String = "") {
            let button = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
            button.target = self
        }
        if running == nil {
            item("Capture selection…", #selector(region), "s")
            item("Capture window…", #selector(window))
            item("Capture main display", #selector(screen))
            item("Copy text from selection…", #selector(text))
            menu.addItem(.separator())
            item("Record selection…", #selector(movie), "r")
            item("Record main display", #selector(fullMovie))
            item(microphone ? "✓ Microphone" : "Microphone", #selector(toggleAudio))
        } else {
            item(recording ? "Stop recording" : "Cancel capture", #selector(stop), ".")
        }
        menu.addItem(.separator())
        if recent != nil { item("Show latest capture", #selector(latest)) }
        item("Open captures", #selector(openFolder), "o")
        item("About Screen Khan", #selector(about))
        if running == nil { item("Quit", #selector(quit), "q") }
        status.menu = menu
    }
    func alert(_ message: String) {
        NSApp.activate(ignoringOtherApps: true)
        let box = NSAlert()
        box.messageText = "Screen Khan"
        box.informativeText = message
        box.runModal()
    }
    @objc func region() { capture(["-i","-s"]) }
    @objc func screen() { capture(["-m"]) }
    @objc func window() { capture(["-i","-w"]) }
    @objc func text() { capture(["-i","-s"], ocr: true) }
    @objc func movie() { capture(["-i","-v"], video: true) }
    @objc func fullMovie() { capture(["-m","-v"], video: true) }
    @objc func toggleAudio() { microphone.toggle(); refresh() }
    @objc func stop() { if let p = running, p.isRunning { p.interrupt() } }
    @objc func latest() { if let url = recent { NSWorkspace.shared.activateFileViewerSelecting([url]) } }
    @objc func openFolder() {
        do { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); NSWorkspace.shared.open(folder) }
        catch { alert(error.localizedDescription) }
    }
    @objc func about() { alert("Screen Khan — اسکرین خوان  2.5\nImages and movies stay in Pictures/Screen Khan. Text recognition copies text to the clipboard. Press Esc to cancel a selection.") }
    @objc func quit() { NSApp.terminate(nil) }
    func capture(_ options: [String], video: Bool = false, ocr: Bool = false) {
        guard running == nil else { return }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let name = "Screen Khan " + formatter.string(from: Date()) + "-" + UUID().uuidString.prefix(6)
        let url = (ocr ? FileManager.default.temporaryDirectory : folder).appendingPathComponent(String(name)).appendingPathExtension(video ? "mov" : "png")
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        p.arguments = options + (video && microphone ? ["-g"] : []) + ["-x",url.path]
        p.terminationHandler = { [weak self] process in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.running = nil
                self.status.button?.title = "▣ Screen Khan"
                defer { self.refresh() }
                guard (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) ?? 0 > 0 else {
                    if !options.contains("-i") { self.alert("No file saved. Check Screen Recording access in System Settings.") }
                    return
                }
                if ocr {
                    defer { try? FileManager.default.removeItem(at: url) }
                    do {
                        let request = VNRecognizeTextRequest()
                        try VNImageRequestHandler(url: url, options: [:]).perform([request])
                        let value = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
                        if value.isEmpty { self.alert("No text detected."); return }
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(value, forType: .string)
                        self.alert("Text copied to clipboard.")
                    } catch { self.alert(error.localizedDescription) }
                } else { self.recent = url }
            }
        }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try p.run()
            running = p
            recording = video
            status.button?.title = video ? "🔴 Stop · Screen Khan" : "▣ Screen Khan"
            refresh()
        } catch { alert(error.localizedDescription) }
    }
}
let app = NSApplication.shared
let delegate = CaptureApp()
app.delegate = delegate
app.run()
