import Foundation
import ServiceManagement

public final class LaunchAtLoginManager {
    private static let launchAgentUrl: URL = {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return home.appendingPathComponent("Library/LaunchAgents/com.klick.mac.plist")
    }()

    /// Registers or unregisters the app as a login item.
    ///
    /// Uses `SMAppService` (macOS 13+). Only if that fails (e.g. ad-hoc signed builds it
    /// rejects) does it fall back to a LaunchAgent plist, so the app is never registered
    /// twice and launched twice at login.
    public static func setLaunchAtLogin(_ enabled: Bool) {
        if enabled {
            if registerWithServiceManagement() {
                removeLaunchAgent()
            } else {
                installLaunchAgent()
            }
        } else {
            unregisterFromServiceManagement()
            removeLaunchAgent()
        }
    }

    private static func registerWithServiceManagement() -> Bool {
        guard #available(macOS 13.0, *) else { return false }
        let service = SMAppService.mainApp
        if service.status == .enabled { return true }
        do {
            try service.register()
            // `.requiresApproval` means it is registered but the user has to allow it in
            // System Settings > General > Login Items; that still counts as handled.
            return service.status == .enabled || service.status == .requiresApproval
        } catch {
            print("LaunchAtLogin: SMAppService register failed, using LaunchAgent fallback: \(error)")
            return false
        }
    }

    private static func unregisterFromServiceManagement() {
        guard #available(macOS 13.0, *) else { return }
        let service = SMAppService.mainApp
        guard service.status == .enabled || service.status == .requiresApproval else { return }
        do {
            try service.unregister()
        } catch {
            print("LaunchAtLogin: SMAppService unregister failed: \(error)")
        }
    }

    private static func installLaunchAgent() {
        let appPath = Bundle.main.bundleURL.pathExtension == "app"
            ? Bundle.main.bundleURL.path
            : "/Applications/Klick.app"
        let plistContent = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>Label</key>
            <string>com.klick.mac</string>
            <key>ProgramArguments</key>
            <array>
                <string>/usr/bin/open</string>
                <string>-a</string>
                <string>\(appPath)</string>
            </array>
            <key>RunAtLoad</key>
            <true/>
            <key>ProcessType</key>
            <string>Interactive</string>
        </dict>
        </plist>
        """
        let fileManager = FileManager.default
        do {
            try fileManager.createDirectory(at: launchAgentUrl.deletingLastPathComponent(), withIntermediateDirectories: true)
            try plistContent.write(to: launchAgentUrl, atomically: true, encoding: .utf8)
            print("LaunchAtLogin: Registered LaunchAgent at \(launchAgentUrl.path)")
        } catch {
            print("LaunchAtLogin: Failed to write LaunchAgent: \(error)")
        }
    }

    private static func removeLaunchAgent() {
        let fileManager = FileManager.default
        guard fileManager.fileExists(atPath: launchAgentUrl.path) else { return }
        try? fileManager.removeItem(at: launchAgentUrl)
        print("LaunchAtLogin: Removed LaunchAgent at \(launchAgentUrl.path)")
    }
}
