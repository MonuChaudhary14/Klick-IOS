import Cocoa
import SwiftUI
import Combine

@MainActor
public final class MenuBarController: NSObject, NSWindowDelegate {
    public static var shared: MenuBarController?

    private var statusItem: NSStatusItem!
    private var mainWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()
    private var hasPromptedAccessibility = false

    public override init() {
        super.init()
        MenuBarController.shared = self
        setupMainWindow()
        setupStatusItem()
        // Keep the window background and system controls (text fields, menus, scroll bars)
        // in step with the colour theme.
        ConfigManager.shared.$theme
            .receive(on: RunLoop.main)
            .sink { [weak self] id in
                MainActor.assumeIsolated { self?.applyTheme(AppTheme.find(id)) }
            }
            .store(in: &cancellables)

        ConfigManager.shared.$profileId
            .receive(on: RunLoop.main)
            .sink { [weak self] id in
                MainActor.assumeIsolated { self?.updateStatusItemTitle(profileId: id) }
            }
            .store(in: &cancellables)

        CustomSoundStore.shared.$switches
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.updateStatusItemTitle() }
            }
            .store(in: &cancellables)
    }

    private func applyTheme(_ theme: AppTheme) {
        NSApp.appearance = theme.appearance
        mainWindow?.appearance = theme.appearance
        mainWindow?.backgroundColor = theme.windowBackground
    }

    public func setupMainWindow() {
        let view = DesignerControlView()
        let hosting = NSHostingController(rootView: view)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 920, height: 610),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.center()
        window.title = "Klick"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        let theme = AppTheme.find(ConfigManager.shared.theme)
        window.backgroundColor = theme.windowBackground
        window.appearance = theme.appearance
        NSApp.appearance = theme.appearance
        window.contentViewController = hosting
        window.delegate = self
        window.setFrameAutosaveName("KlickMainWindow")

        self.mainWindow = window

        // Resign text-field focus when clicking anywhere outside a text field
        NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            guard let self, let window = self.mainWindow, event.window == window,
                  let hit = window.contentView?.hitTest(event.locationInWindow),
                  !(hit is NSTextView || hit is NSTextField) else {
                return event
            }
            window.makeFirstResponder(nil)
            return event
        }

        // Start hidden in background: window opens when clicking the menu bar icon
    }

    public func openMainWindow() {
        if let window = mainWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        } else {
            setupMainWindow()
            mainWindow?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
        DispatchQueue.main.async { [weak self] in
            self?.mainWindow?.makeFirstResponder(nil)
        }
        if !InputMonitor.shared.checkAccessibility() && !hasPromptedAccessibility {
            hasPromptedAccessibility = true
            InputMonitor.shared.requestAccessibility()
        }
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(statusBarButtonClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        updateStatusItemTitle()
    }

    private func updateStatusItemTitle(profileId: String = ConfigManager.shared.profileId) {
        guard let button = statusItem.button else { return }
        let profile = Profiles.find(profileId)
        button.title = "⌨️ \(profile.name)"
    }

    @objc private func statusBarButtonClicked(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            showQuickContextMenu()
            return
        }

        // Left click: toggle main window
        if let window = mainWindow, window.isVisible {
            if window.isKeyWindow {
                window.orderOut(nil)
            } else {
                window.makeKeyAndOrderFront(nil)
                NSApp.activate(ignoringOtherApps: true)
                _ = InputMonitor.shared.checkAccessibility() // refresh the banner (e.g. access revoked)
            }
        } else {
            openMainWindow()
        }
    }

    private func showQuickContextMenu() {
        let menu = NSMenu()
        let config = ConfigManager.shared
        let profile = Profiles.find(config.profileId)

        let titleItem = NSMenuItem(title: "Klick: \(profile.name)", action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)

        let openPanelItem = NSMenuItem(title: "Open Klick Window", action: #selector(openWindowFromMenu), keyEquivalent: "o")
        openPanelItem.target = self
        menu.addItem(openPanelItem)

        let soundItem = NSMenuItem(
            title: config.isSoundOn ? "Sound: Enabled ✓" : "Sound: Muted",
            action: #selector(quickToggleSound),
            keyEquivalent: "m"
        )
        soundItem.target = self
        menu.addItem(soundItem)

        let loginItem = NSMenuItem(
            title: config.launchAtLogin ? "Launch at Login: Enabled ✓" : "Launch at Login: Disabled",
            action: #selector(quickToggleLaunchAtLogin),
            keyEquivalent: "l"
        )
        loginItem.target = self
        menu.addItem(loginItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit Klick", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func openWindowFromMenu() {
        openMainWindow()
    }

    @objc private func quickToggleSound() {
        AudioEngine.shared.toggleSound()
        updateStatusItemTitle()
    }

    @objc private func quickToggleLaunchAtLogin() {
        ConfigManager.shared.launchAtLogin.toggle()
    }

    @objc private func quitApp() {
        ConfigManager.shared.save()
        InputMonitor.shared.stop()
        NSApplication.shared.terminate(nil)
    }

    // Keep running in menu bar even when window is closed
    public func windowShouldClose(_ sender: NSWindow) -> Bool {
        sender.orderOut(nil)
        return false
    }
}
