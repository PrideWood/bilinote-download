import AppKit
import Foundation

final class Launcher: NSObject, NSApplicationDelegate {
    private let url = URL(string: "http://127.0.0.1:43128/")!
    private let instance = UUID().uuidString
    private let server = Process()
    private var ready = false
    private var stopping = false
    private var deadline = Date()
    private var logURL: URL?
    private let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 1
        configuration.connectionProxyDictionary = [:]
        return URLSession(configuration: configuration)
    }()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        let openItem = NSMenuItem(title: "在浏览器中打开 BiliNote", action: #selector(openPage), keyEquivalent: "o")
        openItem.target = self
        appMenu.addItem(openItem)
        appMenu.addItem(.separator())
        appMenu.addItem(NSMenuItem(title: "退出 BiliNote", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        appItem.submenu = appMenu
        menu.addItem(appItem)
        NSApp.mainMenu = menu
        do {
            try startServer()
            deadline = Date().addingTimeInterval(15)
            checkReadiness()
        } catch {
            showFailure(error.localizedDescription)
        }
    }

    private func startServer() throws {
        let resources = Bundle.main.resourceURL!
        let binary = resources.appendingPathComponent("bin", isDirectory: true)
        let manager = FileManager.default
        let data = try manager.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                   appropriateFor: nil, create: true).appendingPathComponent("BiliNote", isDirectory: true)
        try manager.createDirectory(at: data, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let log = data.appendingPathComponent("server.log")
        logURL = log
        if !manager.fileExists(atPath: log.path) {
            manager.createFile(atPath: log.path, contents: nil, attributes: [.posixPermissions: 0o600])
        }
        let output = try FileHandle(forWritingTo: log)
        try output.truncate(atOffset: 0)
        server.executableURL = binary.appendingPathComponent("node")
        server.arguments = [resources.appendingPathComponent("runtime/server/dist/server.js").path]
        server.currentDirectoryURL = data
        server.standardOutput = output
        server.standardError = output
        server.environment = [
            "HOME": NSHomeDirectory(),
            "TMPDIR": NSTemporaryDirectory(),
            "PATH": "\(binary.path):/usr/bin:/bin:/usr/sbin:/sbin",
            "PORT": String(url.port!),
            "UPLOAD_DIR": data.appendingPathComponent("uploads").path,
            "WHISPER_MODELS_DIR": data.appendingPathComponent("models").path,
            "WHISPER_BIN_PATH": binary.appendingPathComponent("whisper-cli").path,
            "ONLINE_VIDEO_DOWNLOADER_BIN_PATH": binary.appendingPathComponent("yt-dlp").path,
            "BILINOTE_INSTANCE": instance,
            "BILINOTE_LAUNCHER_PID": String(ProcessInfo.processInfo.processIdentifier),
            "NODE_ENV": "production"
        ]
        try server.run()
    }

    private func checkReadiness() {
        guard !stopping else { return }
        guard server.isRunning, Date() < deadline else {
            showFailure("本机服务未能启动。请检查端口 43128 是否被其他程序占用。")
            return
        }
        let request = URLRequest(url: url.appendingPathComponent("api/health"), cachePolicy: .reloadIgnoringLocalCacheData)
        session.dataTask(with: request) { _, response, _ in
            let matched = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "X-BiliNote-Instance") == self.instance
            DispatchQueue.main.async {
                guard !self.stopping else { return }
                if matched {
                    self.ready = true
                    self.openPage()
                } else {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { self.checkReadiness() }
                }
            }
        }.resume()
    }

    @objc private func openPage() {
        if ready { NSWorkspace.shared.open(url) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openPage()
        return false
    }

    private func showFailure(_ detail: String) {
        let alert = NSAlert()
        alert.messageText = "无法启动 BiliNote"
        alert.informativeText = [detail, logURL?.path].compactMap { $0 }.joined(separator: "\n\n")
        alert.addButton(withTitle: "退出")
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
        NSApp.terminate(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopping = true
        session.invalidateAndCancel()
        if server.isRunning { server.terminate() }
    }
}

let app = NSApplication.shared
let launcher = Launcher()
app.setActivationPolicy(.regular)
app.delegate = launcher
app.run()
