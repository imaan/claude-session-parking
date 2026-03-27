import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            handleURL(url)
        }
    }

    func handleURL(_ url: URL) {
        let log = NSHomeDirectory() + "/.claude/claude-resume.log"
        let timestamp = ISO8601DateFormatter().string(from: Date())

        func appendLog(_ msg: String) {
            let line = "\(timestamp): \(msg)\n"
            if let data = line.data(using: .utf8) {
                if FileManager.default.fileExists(atPath: log) {
                    if let handle = FileHandle(forWritingAtPath: log) {
                        handle.seekToEndOfFile()
                        handle.write(data)
                        handle.closeFile()
                    }
                } else {
                    FileManager.default.createFile(atPath: log, contents: data)
                }
            }
        }

        appendLog("Received URL: \(url.absoluteString)")

        guard let host = url.host, !host.isEmpty else {
            appendLog("No session ID in URL")
            return
        }
        let sessionID = host

        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let cwdEncoded = components.queryItems?.first(where: { $0.name == "cwd" })?.value,
              !cwdEncoded.isEmpty else {
            appendLog("No cwd in URL")
            return
        }
        let cwd = cwdEncoded

        appendLog("Parsed session=\(sessionID) cwd=\(cwd)")

        guard FileManager.default.fileExists(atPath: cwd) else {
            appendLog("Directory not found: \(cwd)")
            return
        }

        let cmux = "/Applications/cmux.app/Contents/Resources/bin/cmux"
        let process = Process()
        process.executableURL = URL(fileURLWithPath: cmux)
        process.arguments = ["new-workspace", "--cwd", cwd, "--command", "claude -r \(sessionID) --fork-session"]

        do {
            try process.run()
            appendLog("cmux launched")
        } catch {
            appendLog("cmux failed: \(error)")
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            NSApplication.shared.terminate(nil)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
