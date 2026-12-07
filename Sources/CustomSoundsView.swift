import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// Sheet for importing custom switches and giving keys their own sounds.
struct CustomSoundsView: View {
    @ObservedObject private var store = CustomSoundStore.shared
    @ObservedObject private var config = ConfigManager.shared
    @Environment(\.dismiss) private var dismiss

    private enum Tab: String, CaseIterable { case keys = "Key Sounds", switches = "Custom Switches" }
    @State private var tab: Tab = .keys

    // Switch import flow
    @State private var pendingURLs: [URL] = []
    @State private var importName: String = ""
    @State private var renamingSwitchId: String?
    @State private var renameText: String = ""

    // Key sounds
    @State private var selectedKeys: Set<Int> = []
    @State private var renamingSoundId: String?
    @State private var keyMonitor: Any?

    @State private var isWorking = false
    @State private var errorMessage: String?
    @State private var infoMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text("Custom Sounds")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                KlickSegmented(Tab.allCases.map { (id: $0, label: $0.rawValue) }, selection: tab) { tab = $0 }
                    .frame(width: 280)
                Spacer()
                if isWorking {
                    ProgressView().controlSize(.small)
                }
                pillButton("Done", primary: true) { dismiss() }
            }

            statusLine

            switch tab {
            case .keys: keySoundsTab
            case .switches: switchesTab
            }
        }
        .id(config.theme) // redraw everything if the theme changes
        .padding(20)
        .frame(width: 760, height: 560)
        .background(KlickPalette.plum)
        .foregroundColor(KlickPalette.milk)
        .onAppear(perform: startKeyMonitor)
        .onDisappear(perform: stopKeyMonitor)
    }

    @ViewBuilder
    private var statusLine: some View {
        if let errorMessage {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(KlickPalette.danger)
                Text(errorMessage)
                    .font(.system(size: 11))
                Spacer()
                Button(action: { self.errorMessage = nil }) {
                    Image(systemName: "xmark").font(.system(size: 9, weight: .bold))
                }
                .buttonStyle(.plain)
            }
            .padding(8)
            .background(KlickPalette.danger.opacity(0.12))
            .cornerRadius(7)
        } else if let infoMessage {
            Text(infoMessage)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(KlickPalette.lime)
        }
    }

    // MARK: - Custom Switches

    private var switchesTab: some View {
        card(title: "Custom Switches",
             hint: "Pick one or more clips. Files named with \"space\", \"enter\"/\"shift\" or \"up\"/\"release\" fill those slots; the rest are key presses.") {
            if pendingURLs.isEmpty {
                pillButton("Import Switch…") { pickSwitchFiles() }
                    .disabled(isWorking)
            } else {
                HStack(spacing: 8) {
                    inputField("Switch name", text: $importName)
                    Text("\(pendingURLs.count) file\(pendingURLs.count == 1 ? "" : "s")")
                        .font(.system(size: 10.5))
                        .foregroundColor(KlickPalette.lilac.opacity(0.7))
                    pillButton("Create", primary: true) { createSwitch() }
                        .disabled(isWorking)
                    pillButton("Cancel") { pendingURLs = [] }
                }
            }
        } content: {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 6) {
                    if store.switches.isEmpty {
                        emptyRow("No custom switches yet.")
                    }
                    ForEach(store.switches, id: \.id) { profile in
                        HStack(spacing: 8) {
                            Circle().fill(Color(hex: profile.color)).frame(width: 9, height: 9)
                            if renamingSwitchId == profile.id {
                                inputField("Name", text: $renameText)
                                pillButton("Save", primary: true) {
                                    store.renameSwitch(id: profile.id, name: renameText)
                                    renamingSwitchId = nil
                                }
                                pillButton("Cancel") { renamingSwitchId = nil }
                            } else {
                                Text(profile.name)
                                    .font(.system(size: 12, weight: config.profileId == profile.id ? .bold : .medium))
                                    .foregroundColor(config.profileId == profile.id ? KlickPalette.lime : KlickPalette.milk)
                                Spacer()
                                pillButton("Use", kind: .quiet) { AudioEngine.shared.loadProfile(profile.id, playPreview: true) }
                                pillButton("Rename", kind: .quiet) {
                                    renameText = profile.name
                                    renamingSwitchId = profile.id
                                }
                                pillButton("Delete", kind: .destructive) { store.deleteSwitch(id: profile.id) }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - Key Sounds

    private var keySoundsTab: some View {
        card(title: "Key Sounds",
             hint: "Select keys by clicking them or pressing them, then give them a sound. Many keys can share one sound; it replaces their press sound on every switch.") {
            EmptyView()
        } content: {
            VStack(alignment: .leading, spacing: 10) {
                KeyboardLayoutView(
                    selected: selectedKeys,
                    assignments: store.keyAssignments,
                    library: store.keySoundLibrary,
                    onToggle: toggleKey
                )
                keySelectionToolbar
                Divider().overlay(KlickPalette.border)
                soundLibraryList
            }
        }
    }

    private var keySelectionToolbar: some View {
        let hasSelection = !selectedKeys.isEmpty
        return HStack(spacing: 8) {
            Text(hasSelection
                 ? "\(selectedKeys.count) key\(selectedKeys.count == 1 ? "" : "s") selected"
                 : "Click keys or press them to select")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(hasSelection ? KlickPalette.lime : KlickPalette.lilac.opacity(0.6))
            Spacer()
            pillButton("New Sound from File…", primary: true) { newSoundForSelection() }
                .disabled(!hasSelection || isWorking)
            Menu {
                ForEach(store.keySoundLibrary) { sound in
                    Button(sound.name) { assignSelection(to: sound) }
                }
            } label: {
                HStack(spacing: 5) {
                    Text("Use Existing")
                    Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold))
                }
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundColor(KlickPalette.milk.opacity(0.88))
                .padding(.horizontal, 9)
                .frame(height: 24)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(KlickPalette.plumInput))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(KlickPalette.border, lineWidth: 1))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .disabled(!hasSelection || store.keySoundLibrary.isEmpty)
            pillButton("Remove Sound") { unassignSelection() }
                .disabled(!hasSelection || !selectedKeys.contains { store.keyAssignments[$0] != nil })
            pillButton("Clear") { selectedKeys = [] }
                .disabled(!hasSelection)
        }
    }

    private var soundLibraryList: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 6) {
                if store.keySoundLibrary.isEmpty {
                    emptyRow("No key sounds yet. Select some keys and choose “New Sound from File…”.")
                }
                ForEach(store.keySoundLibrary) { sound in
                    HStack(spacing: 8) {
                        Circle().fill(Color(hex: sound.color)).frame(width: 9, height: 9)
                        if renamingSoundId == sound.id {
                            inputField("Name", text: $renameText)
                            pillButton("Save", primary: true) {
                                attempt { try store.renameKeySound(id: sound.id, name: renameText) }
                                renamingSoundId = nil
                            }
                            pillButton("Cancel") { renamingSoundId = nil }
                            Spacer()
                        } else {
                            Text(sound.name)
                                .font(.system(size: 12, weight: .semibold))
                                .lineLimit(1)
                                .frame(width: 130, alignment: .leading)
                            Text(sound.keyCodes.isEmpty ? "No keys" : sound.keyCodes.map(KeyMap.displayName).joined(separator: ", "))
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundColor(KlickPalette.lilac.opacity(sound.keyCodes.isEmpty ? 0.45 : 0.8))
                                .lineLimit(1)
                                .truncationMode(.tail)
                            Spacer(minLength: 4)
                            Button {
                                attempt { try store.setKeySoundEnabled(id: sound.id, isEnabled: !sound.isEnabled) }
                            } label: {
                                ZStack(alignment: sound.isEnabled ? .trailing : .leading) {
                                    Capsule()
                                        .fill(sound.isEnabled ? KlickPalette.lime : KlickPalette.lilac.opacity(0.25))
                                    Circle()
                                        .fill(sound.isEnabled ? KlickPalette.limeText : KlickPalette.milk.opacity(0.9))
                                        .padding(2)
                                        .shadow(color: .black.opacity(0.2), radius: 1, y: 0.5)
                                }
                                .frame(width: 24, height: 14)
                                .contentShape(Capsule())
                                .animation(.easeOut(duration: 0.15), value: sound.isEnabled)
                            }
                            .buttonStyle(.plain)
                            .focusable(false)
                            .help(sound.isEnabled ? "Disable this key sound" : "Activate this key sound")
                            pillButton("Play", kind: .quiet) { AudioEngine.shared.previewKeySound(soundId: sound.id) }
                            pillButton("Select Keys", kind: .quiet) { selectedKeys = Set(sound.keyCodes) }
                                .disabled(sound.keyCodes.isEmpty)
                            pillButton("Rename", kind: .quiet) {
                                renameText = sound.name
                                renamingSoundId = sound.id
                            }
                            pillButton("Delete", kind: .destructive) {
                                attempt { try store.deleteKeySound(id: sound.id) }
                                infoMessage = "Deleted “\(sound.name)”."
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Key Selection

    private func toggleKey(_ code: Int) {
        if selectedKeys.contains(code) {
            selectedKeys.remove(code)
        } else {
            selectedKeys.insert(code)
        }
    }

    /// While the sheet is open, physically pressed keys toggle their selection on the keyboard.
    private func startKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            guard tab == .keys, !Self.isEditingText else { return event }
            let code = Int(event.keyCode)
            guard KeyboardLayoutView.allCodes.contains(code) else { return event }

            switch event.type {
            case .keyDown:
                // Leave Esc and shortcuts (e.g. ⌘W) to the system.
                if code == 53 || event.modifierFlags.contains(.command) { return event }
                if !event.isARepeat { toggleKey(code) }
                return nil
            case .flagsChanged:
                if code == 57 {
                    toggleKey(code)
                } else if let mask = InputMonitor.modifierFlag(for: code),
                          event.cgEvent?.flags.contains(mask) == true {
                    toggleKey(code) // on press only
                }
                return event
            default:
                return event
            }
        }
    }

    private func stopKeyMonitor() {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
        }
        keyMonitor = nil
    }

    /// True while a text field (switch name, rename) has keyboard focus.
    private static var isEditingText: Bool {
        NSApp.keyWindow?.firstResponder is NSText
    }

    // MARK: - Actions

    private func openAudioPanel(multiple: Bool) -> [URL] {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = multiple
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.audio]
        panel.message = multiple ? "Choose the clips for your switch" : "Choose a sound"
        return panel.runModal() == .OK ? panel.urls : []
    }

    private func pickSwitchFiles() {
        let urls = openAudioPanel(multiple: true)
        guard !urls.isEmpty else { return }
        pendingURLs = urls
        importName = urls.count > 1 ? urls[0].deletingLastPathComponent().lastPathComponent : "My Switch"
    }

    private func createSwitch() {
        let urls = pendingURLs
        let name = importName
        run {
            let profile = try await store.importSwitch(name: name, urls: urls)
            pendingURLs = []
            AudioEngine.shared.loadProfile(profile.id, playPreview: true)
            infoMessage = "Created “\(profile.name)”."
        }
    }

    private func newSoundForSelection() {
        let keys = Array(selectedKeys)
        guard let url = openAudioPanel(multiple: false).first else { return }
        run {
            let sound = try await store.addKeySound(from: url, to: keys)
            selectedKeys = []
            AudioEngine.shared.previewKeySound(soundId: sound.id)
            infoMessage = "“\(sound.name)” now plays on \(Self.keyCount(keys.count))."
        }
    }

    private func assignSelection(to sound: KeySoundInfo) {
        let keys = Array(selectedKeys)
        attempt {
            try store.assign(keys: keys, soundId: sound.id)
            selectedKeys = []
            AudioEngine.shared.previewKeySound(soundId: sound.id)
            infoMessage = "“\(sound.name)” now plays on \(Self.keyCount(keys.count))."
        }
    }

    private func unassignSelection() {
        let keys = Array(selectedKeys)
        attempt {
            try store.unassign(keys: keys)
            selectedKeys = []
            infoMessage = "Removed custom sounds from \(Self.keyCount(keys.count))."
        }
    }

    private static func keyCount(_ n: Int) -> String {
        "\(n) key\(n == 1 ? "" : "s")"
    }

    private func attempt(_ work: () throws -> Void) {
        errorMessage = nil
        infoMessage = nil
        do {
            try work()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func run(_ work: @escaping @MainActor () async throws -> Void) {
        errorMessage = nil
        infoMessage = nil
        isWorking = true
        Task { @MainActor in
            do {
                try await work()
            } catch {
                errorMessage = error.localizedDescription
            }
            isWorking = false
        }
    }

    // MARK: - Building Blocks

    private func card<Header: View, Content: View>(
        title: String,
        hint: String,
        @ViewBuilder header: () -> Header,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(KlickPalette.lilac.opacity(0.8))
                Spacer()
                header()
            }
            Text(hint)
                .font(.system(size: 10.5))
                .foregroundColor(KlickPalette.lilac.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
            content()
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(KlickPalette.plumInput)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(KlickPalette.border, lineWidth: 1))
    }

    private func emptyRow(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundColor(KlickPalette.lilac.opacity(0.5))
            .padding(.vertical, 4)
    }

    private func inputField(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .textFieldStyle(.plain)
            .font(.system(size: 11.5))
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(KlickPalette.plumDark)
            .cornerRadius(6)
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(KlickPalette.border, lineWidth: 1))
            .frame(maxWidth: 200)
    }

    private func pillButton(_ label: String, primary: Bool = false, kind: KlickButtonKind = .secondary,
                            action: @escaping () -> Void) -> some View {
        Button(label, action: action)
            .buttonStyle(KlickButtonStyle(primary ? .primary : kind, size: .small))
            .focusable(false)
    }
}

// MARK: - Visual Keyboard

/// A Mac-style keyboard where each key shows its custom sound (colour) and selection state.
struct KeyboardLayoutView: View {
    let selected: Set<Int>
    let assignments: [Int: String]
    let library: [KeySoundInfo]
    let onToggle: (Int) -> Void

    struct Cap {
        let code: Int
        let label: String
        let units: CGFloat
    }

    /// Width of one key unit, the gap between keys and the key height (points).
    private static let unit: CGFloat = 45
    private static let gap: CGFloat = 3
    private static let keyHeight: CGFloat = 30

    // Every row is 15 units wide. Codes are macOS virtual key codes.
    static let rows: [[Cap]] = [
        [Cap(code: 53, label: "esc", units: 1.5)]
            + zip([122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111], 1...12).map { Cap(code: $0, label: "F\($1)", units: 1) }
            + [Cap(code: 117, label: "⌦", units: 1.5)],
        zip([50, 18, 19, 20, 21, 23, 22, 26, 28, 25, 29, 27, 24], ["`", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="])
            .map { Cap(code: $0, label: $1, units: 1) }
            + [Cap(code: 51, label: "⌫", units: 2)],
        [Cap(code: 48, label: "⇥ tab", units: 1.5)]
            + zip([12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 33, 30], ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", "[", "]"])
                .map { Cap(code: $0, label: $1, units: 1) }
            + [Cap(code: 42, label: "\\", units: 1.5)],
        [Cap(code: 57, label: "⇪ caps", units: 1.75)]
            + zip([0, 1, 2, 3, 5, 4, 38, 40, 37, 41, 39], ["A", "S", "D", "F", "G", "H", "J", "K", "L", ";", "'"])
                .map { Cap(code: $0, label: $1, units: 1) }
            + [Cap(code: 36, label: "return ↩", units: 2.25)],
        [Cap(code: 56, label: "⇧ shift", units: 2.25)]
            + zip([6, 7, 8, 9, 11, 45, 46, 43, 47, 44], ["Z", "X", "C", "V", "B", "N", "M", ",", ".", "/"])
                .map { Cap(code: $0, label: $1, units: 1) }
            + [Cap(code: 60, label: "shift ⇧", units: 1.75), Cap(code: 126, label: "↑", units: 1)],
        [
            Cap(code: 59, label: "⌃ ctrl", units: 1.25), Cap(code: 58, label: "⌥ opt", units: 1.25),
            Cap(code: 55, label: "⌘ cmd", units: 1.25), Cap(code: 49, label: "space", units: 6.25),
            Cap(code: 54, label: "⌘", units: 1), Cap(code: 61, label: "⌥", units: 1),
            Cap(code: 123, label: "←", units: 1), Cap(code: 125, label: "↓", units: 1), Cap(code: 124, label: "→", units: 1),
        ],
    ]

    static let allCodes: Set<Int> = Set(rows.flatMap { $0.map(\.code) })

    var body: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            ForEach(Self.rows.indices, id: \.self) { row in
                HStack(spacing: Self.gap) {
                    ForEach(Self.rows[row], id: \.code) { cap in keyView(cap) }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func keyView(_ cap: Cap) -> some View {
        let sound = assignments[cap.code].flatMap { id in library.first { $0.id == id } }
        let tint = sound.map { Color(hex: $0.color) }
        let isSelected = selected.contains(cap.code)
        let shape = RoundedRectangle(cornerRadius: 5, style: .continuous)

        return Button(action: { onToggle(cap.code) }) {
            ZStack(alignment: .topTrailing) {
                shape.fill(tint.map { $0.opacity(0.28) } ?? KlickPalette.plumPlate)
                // Thick bottom edge in the sound's colour, like a coloured keycap.
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    Rectangle().fill(tint ?? Color.black.opacity(0.25)).frame(height: tint == nil ? 2 : 3)
                }
                .clipShape(shape)
                Text(cap.label)
                    .font(.system(size: cap.label.count > 2 ? 9 : 11, weight: .semibold, design: .rounded))
                    .foregroundColor(tint == nil ? KlickPalette.milk.opacity(0.8) : KlickPalette.milk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if let tint {
                    Circle().fill(tint).frame(width: 5, height: 5).padding(4)
                }
                shape.stroke(isSelected ? KlickPalette.lime : (tint?.opacity(0.7) ?? KlickPalette.border),
                             lineWidth: isSelected ? 2 : 1)
            }
            .frame(width: cap.units * Self.unit - Self.gap, height: Self.keyHeight)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .help(sound.map { "\(KeyMap.displayName(cap.code)): \($0.name)" } ?? KeyMap.displayName(cap.code))
    }
}
