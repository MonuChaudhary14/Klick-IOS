import Cocoa

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var menuBarController: MenuBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        print("Klick: Starting background mechanical keyboard audio engine...")

        // Start audio engine
        _ = AudioEngine.shared

        // Start global keyboard monitor
        InputMonitor.shared.start()

        // Create menu bar and main window controller
        menuBarController = MenuBarController()

        print("Klick: Ready! Window and menu bar active.")
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        menuBarController?.openMainWindow()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        ConfigManager.shared.save()
        InputMonitor.shared.stop()
        let pidFile = "/tmp/klick.pid"
        try? FileManager.default.removeItem(atPath: pidFile)
    }
}

@main
struct KlickApp {
    @MainActor
    static func main() {
        setbuf(stdout, nil)

        // Redirect standard output and error to /tmp/klick.log
        if let logPath = "/tmp/klick.log".cString(using: .utf8) {
            freopen(logPath, "a+", stdout)
            freopen(logPath, "a+", stderr)
            setbuf(stdout, nil)
            setbuf(stderr, nil)
        }

        print("--- Klick Launch at \(Date()) (PID: \(getpid())) ---")
        let pidFile = "/tmp/klick.pid"
        if let existingPidStr = try? String(contentsOfFile: pidFile, encoding: .utf8),
           let existingPid = Int32(existingPidStr.trimmingCharacters(in: .whitespacesAndNewlines)) {
            if existingPid != getpid() && kill(existingPid, 0) == 0 {
                print("Klick is already running (PID: \(existingPid)).")
                // Activate existing instance
                NSRunningApplication(processIdentifier: existingPid)?.activate(options: .activateIgnoringOtherApps)
                exit(0)
            }
        }
        try? "\(getpid())".write(toFile: pidFile, atomically: true, encoding: .utf8)

        let app = NSApplication.shared
        // Accessory app policy: runs as a background menu bar utility without a Dock icon
        app.setActivationPolicy(.accessory)
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
