import Cocoa
import CoreGraphics
import Combine

public final class InputMonitor: ObservableObject, @unchecked Sendable {
    public static let shared = InputMonitor()

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    @Published public var isAccessibilityTrusted: Bool = false

    private var accessibilityPollTimer: Timer?

    /// True while the global event tap is installed and receiving keystrokes.
    public var isListening: Bool { eventTap != nil }

    private init() {
        self.isAccessibilityTrusted = AXIsProcessTrustedWithOptions(nil)
        startAccessibilityPolling()
    }

    public func checkAccessibility() -> Bool {
        // Query with nil options to ensure macOS does not return a stale cached value
        let trusted = AXIsProcessTrustedWithOptions(nil) || (self.eventTap != nil)
        DispatchQueue.main.async {
            self.isAccessibilityTrusted = trusted
        }
        return trusted
    }

    public func requestAccessibility() {
        let promptKey = "AXTrustedCheckOptionPrompt" as CFString
        let options: NSDictionary = [promptKey: true]
        let trusted = AXIsProcessTrustedWithOptions(options as CFDictionary)
        print("InputMonitor: requestAccessibility prompt triggered. Trusted: \(trusted)")
        DispatchQueue.main.async {
            self.isAccessibilityTrusted = trusted || (self.eventTap != nil)
        }
    }

    public func openSystemAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    public func start(prompt: Bool = false) {
        // If event tap is already active, ensure status is trusted and return
        if self.eventTap != nil {
            DispatchQueue.main.async {
                self.isAccessibilityTrusted = true
            }
            return
        }

        if !checkAccessibility() {
            if prompt {
                requestAccessibility()
            }
            return
        }

        // Only listen for physical keyboard events (Key Down & Key Up)
        // Modifier keys (shift, control, option, command, caps lock) only send flagsChanged.
        let eventMask = (1 << CGEventType.keyDown.rawValue) |
                        (1 << CGEventType.keyUp.rawValue) |
                        (1 << CGEventType.flagsChanged.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: CGEventMask(eventMask),
            callback: { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
                guard let refcon = refcon else {
                    return Unmanaged.passUnretained(event)
                }
                let monitor = Unmanaged<InputMonitor>.fromOpaque(refcon).takeUnretainedValue()

                if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                    if let t = monitor.eventTap {
                        CGEvent.tapEnable(tap: t, enable: true)
                    }
                    return Unmanaged.passUnretained(event)
                }

                monitor.handleEvent(type: type, event: event)
                return Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            let trusted = AXIsProcessTrustedWithOptions(nil)
            print("InputMonitor: CGEvent.tapCreate failed. AXIsProcessTrustedWithOptions returned \(trusted)")
            DispatchQueue.main.async {
                self.isAccessibilityTrusted = trusted
            }
            return
        }

        self.eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        self.runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        DispatchQueue.main.async {
            self.isAccessibilityTrusted = true
        }
        accessibilityPollTimer?.invalidate()
        accessibilityPollTimer = nil
        print("InputMonitor: Event tap successfully created and listening for keyboard strokes.")
    }

    private func startAccessibilityPolling() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.eventTap == nil else { return }
            self.accessibilityPollTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] timer in
                guard let self = self else {
                    timer.invalidate()
                    return
                }
                
                // If we don't have an event tap yet, attempt to start it only if trusted
                if self.eventTap == nil {
                    let trusted = AXIsProcessTrustedWithOptions(nil)
                    if trusted {
                        let wasUntrusted = !self.isAccessibilityTrusted
                        print("InputMonitor: Accessibility granted in System Settings! Initializing tap...")
                        self.start(prompt: false)
                        if wasUntrusted {
                            Task { @MainActor in
                                MenuBarController.shared?.openMainWindow()
                            }
                        }
                    }
                } else {
                    if !self.isAccessibilityTrusted {
                        self.isAccessibilityTrusted = true
                    }
                    timer.invalidate()
                    self.accessibilityPollTimer = nil
                }
            }
        }
    }

    private func handleEvent(type: CGEventType, event: CGEvent) {
        let keyCode = Int(event.getIntegerValueField(.keyboardEventKeycode))

        switch type {
        case .keyDown:
            // A held key auto-repeats keyDown events; a real switch only sounds once.
            guard event.getIntegerValueField(.keyboardEventAutorepeat) == 0 else { return }
            AudioEngine.shared.playKey(keyCode: keyCode, isUp: false)

        case .keyUp:
            AudioEngine.shared.playKey(keyCode: keyCode, isUp: true)

        case .flagsChanged:
            // Caps Lock toggles its flag on each press, so it only ever plays a press.
            if keyCode == 57 {
                AudioEngine.shared.playKey(keyCode: keyCode, isUp: false)
                return
            }
            guard let mask = InputMonitor.modifierFlag(for: keyCode) else { return }
            AudioEngine.shared.playKey(keyCode: keyCode, isUp: !event.flags.contains(mask))

        default:
            break
        }
    }

    /// The modifier flag a modifier key sets while held (nil for other keys).
    static func modifierFlag(for keyCode: Int) -> CGEventFlags? {
        switch keyCode {
        case 56, 60: return .maskShift
        case 59, 62: return .maskControl
        case 58, 61: return .maskAlternate
        case 55, 54: return .maskCommand
        default: return nil
        }
    }

    public func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            if let source = runLoopSource {
                CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            }
        }
        eventTap = nil
        runLoopSource = nil
        accessibilityPollTimer?.invalidate()
        accessibilityPollTimer = nil
    }
}
