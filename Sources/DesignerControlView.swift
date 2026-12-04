import SwiftUI

// MARK: - Color Hex Extension
extension Color {
    public init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch clean.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 255, 255, 255)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Authentic Klick Palette
/// Colours of the current theme (`ConfigManager.shared.theme`, see Themes.swift).
/// The role names date from the original plum/lime design and are kept for every theme.
public struct KlickPalette {
    private struct Resolved {
        let id: String
        let plum, plumDark, plumPlate, plumInput, border, borderActive: Color
        let milk, lilac, lime, limeText, danger, warning: Color

        init(_ t: AppTheme) {
            id = t.id
            plum = Color(hex: t.plum)
            plumDark = Color(hex: t.plumDark)
            plumPlate = Color(hex: t.plumPlate)
            plumInput = Color(hex: t.plumInput)
            border = Color(hex: t.lilac).opacity(t.borderOpacity)
            borderActive = Color(hex: t.lime).opacity(0.5)
            milk = Color(hex: t.milk)
            lilac = Color(hex: t.lilac)
            lime = Color(hex: t.lime)
            limeText = Color(hex: t.limeText)
            danger = Color(hex: t.danger)
            warning = Color(hex: t.isLight ? "#9A5B00" : "#FFB020")
        }
    }

    // Only read from SwiftUI view bodies (main thread); re-resolved when the theme changes.
    nonisolated(unsafe) private static var cache = Resolved(AppTheme.find(AppTheme.defaultId))

    private static var current: Resolved {
        let id = ConfigManager.shared.theme
        if cache.id != id { cache = Resolved(AppTheme.find(id)) }
        return cache
    }

    public static var plum: Color { current.plum }           // Main background
    public static var plumDark: Color { current.plumDark }   // Deepest background
    public static var plumPlate: Color { current.plumPlate } // Raised surface / switch plate
    public static var plumInput: Color { current.plumInput } // Input wells & recessed cards
    public static var border: Color { current.border }       // Hairline
    public static var borderActive: Color { current.borderActive }

    public static var milk: Color { current.milk }           // Primary text
    public static var lilac: Color { current.lilac }         // Secondary / muted text
    public static var lime: Color { current.lime }           // Accent
    public static var limeText: Color { current.limeText }   // Text on the accent
    public static var danger: Color { current.danger }       // Errors & destructive actions
    public static var warning: Color { current.warning }     // Warnings
}

// MARK: - Authentic Mechanical Keycap Component (.tkey / .cap)
public struct MechanicalKeycapView: View {
    let name: String
    let hexColor: String
    let size: CGFloat
    let isSelected: Bool
    let isPressed: Bool
    let showLabel: Bool

    public init(
        name: String = "",
        hexColor: String,
        size: CGFloat,
        isSelected: Bool = false,
        isPressed: Bool = false,
        showLabel: Bool = false
    ) {
        self.name = name
        self.hexColor = hexColor
        self.size = size
        self.isSelected = isSelected
        self.isPressed = isPressed
        self.showLabel = showLabel
    }

    private var baseColor: Color {
        Color(hex: hexColor)
    }

    private var isDarkCap: Bool {
        let clean = hexColor.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF)
        let g = Double((int >> 8) & 0xFF)
        let b = Double(int & 0xFF)
        let lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
        return lum < 0.55
    }

    public var body: some View {
        let cornerRadius = size * 0.26
        let dishRadius = size * 0.22
        let travel: CGFloat = (isPressed || isSelected) ? size * 0.08 : 0.0

        ZStack {
            // Keycap outer skirt / base
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(baseColor.opacity(0.55))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(Color.black.opacity(0.38))
                )
                .frame(width: size, height: size * 1.04)

            // Inner dished top face
            ZStack {
                RoundedRectangle(cornerRadius: dishRadius)
                    .fill(
                        LinearGradient(
                            colors: [
                                baseColor.opacity(0.95),
                                baseColor
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: dishRadius)
                            .stroke(Color.white.opacity(0.35), lineWidth: 0.8)
                    )

                if showLabel && !name.isEmpty {
                    Text(name)
                        .font(.system(size: max(7.5, size * 0.20), weight: .bold, design: .rounded))
                        .foregroundColor(isDarkCap ? .white : Color(hex: "#1B1230")) // fixed: keycaps keep their own colours
                        .multilineTextAlignment(.center)
                        // One-word names shrink to fit instead of breaking mid-word ("Switchblad/e").
                        .lineLimit(name.contains(" ") ? 2 : 1)
                        .padding(.horizontal, 2)
                        .minimumScaleFactor(0.55)
                }
            }
            .frame(width: size * 0.86, height: size * 0.78)
            .offset(y: (isPressed ? travel + 1 : -1))
        }
        .frame(width: size, height: size * 1.04)
        .overlay(
            Group {
                if isSelected {
                    RoundedRectangle(cornerRadius: cornerRadius + 2)
                        .stroke(KlickPalette.lime, lineWidth: 2)
                        .padding(-2)
                }
            }
        )
    }
}

// MARK: - 2D Tone Pad Component
public struct TonePadView: View {
    @Binding var toneX: Float
    @Binding var toneY: Float
    var onToneChange: ((Float, Float) -> Void)?

    public var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let padInset: CGFloat = 16.0

            let cx = padInset + (w - padInset * 2) * CGFloat((toneX + 1.0) / 2.0)
            let cy = padInset + (h - padInset * 2) * CGFloat((1.0 - (toneY + 1.0) / 2.0))

            ZStack {
                // Background Well
                RoundedRectangle(cornerRadius: 16)
                    .fill(KlickPalette.plumDark)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(KlickPalette.border, lineWidth: 1)
                    )

                // Particle Dot Matrix
                Canvas { context, size in
                    let cols = 15
                    let rows = 9
                    let colStep = (size.width - padInset * 2) / CGFloat(cols - 1)
                    let rowStep = (size.height - padInset * 2) / CGFloat(rows - 1)

                    for c in 0..<cols {
                        for r in 0..<rows {
                            let dx = padInset + CGFloat(c) * colStep
                            let dy = padInset + CGFloat(r) * rowStep
                            let distSq = (dx - cx) * (dx - cx) + (dy - cy) * (dy - cy)
                            let a = exp(-Double(distSq) / 2600.0)

                            let dotRadius: CGFloat = 1.2 + CGFloat(a) * 1.8
                            let opacity = 0.16 + a * 0.75
                            let rect = CGRect(
                                x: dx - dotRadius,
                                y: dy - dotRadius,
                                width: dotRadius * 2,
                                height: dotRadius * 2
                            )
                            context.fill(
                                Path(ellipseIn: rect),
                                with: .color(KlickPalette.lilac.opacity(opacity))
                            )
                        }
                    }

                    // Crosshair Lines
                    var hLine = Path()
                    hLine.move(to: CGPoint(x: padInset, y: cy))
                    hLine.addLine(to: CGPoint(x: size.width - padInset, y: cy))
                    context.stroke(hLine, with: .color(KlickPalette.lime.opacity(0.35)), lineWidth: 1)

                    var vLine = Path()
                    vLine.move(to: CGPoint(x: cx, y: padInset))
                    vLine.addLine(to: CGPoint(x: cx, y: size.height - padInset))
                    context.stroke(vLine, with: .color(KlickPalette.lime.opacity(0.35)), lineWidth: 1)
                }

                // 4 Directional Labels
                VStack {
                    Text("Bright")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(KlickPalette.lilac.opacity(0.65))
                        .padding(.horizontal, 3)
                        .background(KlickPalette.plumDark.cornerRadius(3))
                        .padding(.top, 4)
                    Spacer()
                    Text("Warm")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(KlickPalette.lilac.opacity(0.65))
                        .padding(.horizontal, 3)
                        .background(KlickPalette.plumDark.cornerRadius(3))
                        .padding(.bottom, 4)
                }

                HStack {
                    Text("Thock")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(KlickPalette.lilac.opacity(0.65))
                        .padding(.horizontal, 3)
                        .background(KlickPalette.plumDark.cornerRadius(3))
                        .padding(.leading, 6)
                    Spacer()
                    Text("Clack")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(KlickPalette.lilac.opacity(0.65))
                        .padding(.horizontal, 3)
                        .background(KlickPalette.plumDark.cornerRadius(3))
                        .padding(.trailing, 6)
                }

                // Center Handle
                ZStack {
                    Circle()
                        .fill(KlickPalette.lime)
                        .frame(width: 20, height: 20)
                    Circle()
                        .fill(KlickPalette.plum)
                        .frame(width: 6, height: 6)
                }
                .position(x: cx, y: cy)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { val in
                        let nx = Float(max(-1.0, min(1.0, ((val.location.x - padInset) / (w - padInset * 2)) * 2.0 - 1.0)))
                        let ny = Float(max(-1.0, min(1.0, 1.0 - ((val.location.y - padInset) / (h - padInset * 2)) * 2.0)))
                        toneX = nx
                        toneY = ny
                        onToneChange?(nx, ny)
                    }
            )
        }
    }
}

// MARK: - Isolated Volume Slider (Zero-lag rendering, 0ms gain feedback)
struct VolumeSliderControlView: View {
    @State private var currentVolume: Double = Double(ConfigManager.shared.volume)

    var body: some View {
        VStack(spacing: 3) {
            HStack {
                Text("Volume")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(KlickPalette.lilac.opacity(0.75))
                Spacer()
                Text("\(Int(currentVolume * 100))%")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(KlickPalette.lime)
            }

            Slider(
                value: $currentVolume,
                in: 0.0...1.0,
                onEditingChanged: { isEditing in
                    if !isEditing {
                        ConfigManager.shared.volume = Float(currentVolume)
                        AudioEngine.shared.playSample()
                    }
                }
            )
            .accentColor(KlickPalette.lime)
            .onChange(of: currentVolume) { newVol in
                AudioEngine.shared.setLiveVolume(Float(newVol))
            }
        }
        .padding(.top, 4)
        .onAppear {
            self.currentVolume = Double(ConfigManager.shared.volume)
        }
        .onReceive(ConfigManager.shared.$volume) { newConfigVol in
            if abs(Float(currentVolume) - newConfigVol) > 0.01 {
                self.currentVolume = Double(newConfigVol)
            }
        }
    }
}

// MARK: - Master Control View
public struct DesignerControlView: View {
    @ObservedObject var config = ConfigManager.shared
    @ObservedObject var inputMonitor = InputMonitor.shared
    @ObservedObject var customStore = CustomSoundStore.shared

    @State private var dismissAccessibilityBanner: Bool = false
    @State private var selectedFilter: String = "all"
    @State private var searchQuery: String = ""
    @State private var testInput: String = ""
    @State private var pressedProfileId: String? = nil
    @State private var showCustomSounds: Bool = false
    @State private var showThemePicker: Bool = false

    public init() {}

    private var currentProfile: SwitchProfile {
        Profiles.find(config.profileId)
    }

    private var filteredProfiles: [SwitchProfile] {
        var list = Profiles.all + customStore.switches
        if selectedFilter != "all" {
            list = list.filter { $0.kind.rawValue == selectedFilter }
        }
        if !searchQuery.isEmpty {
            list = list.filter {
                $0.name.localizedCaseInsensitiveContains(searchQuery) ||
                $0.blurb.localizedCaseInsensitiveContains(searchQuery) ||
                $0.feel.localizedCaseInsensitiveContains(searchQuery)
            }
        }
        return list
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Accessibility Warning Banner (if needed and not dismissed)
            if !inputMonitor.isAccessibilityTrusted && !dismissAccessibilityBanner {
                accessibilityAlertBanner
            }

            studioTopBar
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(KlickPalette.plumDark)
                .overlay(
                    Rectangle()
                        .fill(KlickPalette.border)
                        .frame(height: 1),
                    alignment: .bottom
                )

            HStack(spacing: 16) {
                // Left Column: The 48-Key Mechanical Switch Tester Plate
                VStack(spacing: 12) {
                    testerHeaderView
                    switchTesterPlate
                }
                .padding(16)
                .frame(maxWidth: .infinity)

                // Divider
                Rectangle()
                    .fill(KlickPalette.border)
                    .frame(width: 1)
                    .padding(.vertical, 12)

                // Right Column: Active Switch Studio & Acoustics
                VStack(spacing: 14) {
                    activeSwitchCard
                    toneSectionCard
                    Spacer(minLength: 0)
                    controlsFooter
                }
                .frame(width: 330)
                .padding(16)
            }

            // Bottom Type Tester Strip
            typeTesterStrip
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(KlickPalette.plumDark)
                .overlay(
                    Rectangle()
                        .fill(KlickPalette.border)
                        .frame(height: 1),
                    alignment: .top
                )
        }
        // Rebuild the content when the theme changes so every subview re-reads the palette.
        // Applied below this view, so its own @State (filter, search, sheet) is kept.
        .id(config.theme)
        .frame(width: 920, height: 610)
        .background(KlickPalette.plum)
        .foregroundColor(KlickPalette.milk)
        .sheet(isPresented: $showCustomSounds) {
            CustomSoundsView()
        }
    }

    // MARK: - Accessibility Warning Banner
    private var accessibilityAlertBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(KlickPalette.lime)
                .font(.system(size: 13))

            Text("Accessibility permission required to play mechanical clicks across macOS.")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(KlickPalette.milk)

            Spacer()

            Button(action: {
                InputMonitor.shared.openSystemAccessibilitySettings()
            }) {
                Text("Open Settings")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(KlickPalette.limeText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(KlickPalette.lime)
                    .cornerRadius(6)
            }
            .buttonStyle(.plain)
            .focusable(false)

            Button(action: {
                _ = InputMonitor.shared.checkAccessibility()
                if !InputMonitor.shared.isAccessibilityTrusted {
                    InputMonitor.shared.start()
                }
            }) {
                Text("Verify")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(KlickPalette.milk)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(KlickPalette.plumDark)
                    .cornerRadius(6)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(KlickPalette.border, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .focusable(false)

            Button(action: {
                dismissAccessibilityBanner = true
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(KlickPalette.lilac.opacity(0.7))
                    .padding(5)
            }
            .buttonStyle(.plain)
            .focusable(false)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(KlickPalette.plumPlate)
        .overlay(
            Rectangle()
                .fill(KlickPalette.lime.opacity(0.4))
                .frame(height: 1),
            alignment: .bottom
        )
    }

    // MARK: - Studio Top Bar (Notch & Live Status)
    private var studioTopBar: some View {
        HStack(spacing: 14) {
            // App Brand
            HStack(spacing: 8) {
                MechanicalKeycapView(
                    hexColor: currentProfile.color,
                    size: 24,
                    isSelected: false,
                    isPressed: false
                )

                Text("Klick")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(KlickPalette.milk)

                Text("for Mac")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(KlickPalette.lilac.opacity(0.6))
            }

            Spacer()

            // Active Switch Pill
            HStack(spacing: 6) {
                Circle()
                    .fill(Color(hex: currentProfile.color))
                    .frame(width: 8, height: 8)

                Text(currentProfile.name)
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundColor(KlickPalette.milk)

                Text("· \(currentProfile.feel.capitalized)")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(KlickPalette.lilac.opacity(0.7))
            }
            .padding(.horizontal, 11)
            .frame(height: 28)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(KlickPalette.plumInput))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(KlickPalette.border, lineWidth: 1))

            // Colour theme picker
            ThemePickerButton(showPicker: $showThemePicker)

            // Master Sound Toggle
            Button(action: {
                AudioEngine.shared.toggleSound()
            }) {
                Label(config.isSoundOn ? "Sound On" : "Muted",
                      systemImage: config.isSoundOn ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .labelStyle(.titleAndIcon)
                    .frame(minWidth: 82)
            }
            .buttonStyle(KlickButtonStyle(config.isSoundOn ? .primary : .secondary))
            .focusable(false)
            .help(config.isSoundOn ? "Mute all key sounds" : "Turn key sounds back on")
        }
    }

    // MARK: - Tester Header View (Tabs & Search)
    private var testerHeaderView: some View {
        HStack(spacing: 6) {
            // Category Tabs
            KlickSegmented(
                [("all", "All"), ("signature", "Signature"), ("linear", "Linear"), ("tactile", "Tactile"),
                 ("clicky", "Clicky"), ("playful", "Playful"), ("custom", "Custom")],
                selection: selectedFilter,
                equalWidths: false
            ) { selectedFilter = $0 }

            Spacer(minLength: 4)

            // Search
            HStack(spacing: 5) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 10.5))
                    .foregroundColor(KlickPalette.lilac.opacity(0.5))

                TextField("Search", text: $searchQuery)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11))
                    .foregroundColor(KlickPalette.milk)
                    .frame(width: 72)

                if !searchQuery.isEmpty {
                    Button(action: { searchQuery = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 10))
                            .foregroundColor(KlickPalette.lilac.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 9)
            .frame(height: 30)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(KlickPalette.plumDark))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(KlickPalette.border, lineWidth: 1))
        }
    }

    // MARK: - The Switch Tester Plate (8 Columns of Mechanical Keycaps)
    private var switchTesterPlate: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(KlickPalette.plumPlate)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(KlickPalette.border, lineWidth: 1)
                )

            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(minimum: 50, maximum: 64), spacing: 8), count: 6),
                    spacing: 10
                ) {
                    ForEach(filteredProfiles, id: \.id) { profile in
                        switchKeycapButton(profile)
                    }
                }
                .padding(14)

                if selectedFilter == "custom" && customStore.switches.isEmpty {
                    VStack(spacing: 8) {
                        Text("No custom switches yet")
                            .font(.system(size: 12, weight: .bold))
                        Text("Import your own recordings to build a switch.")
                            .font(.system(size: 10.5))
                            .foregroundColor(KlickPalette.lilac.opacity(0.6))
                        Button("Custom Sounds…") { showCustomSounds = true }
                            .buttonStyle(KlickButtonStyle(.primary))
                            .focusable(false)
                    }
                    .padding(.top, 60)
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func switchKeycapButton(_ profile: SwitchProfile) -> some View {
        let isSelected = config.profileId == profile.id
        let isPressed = pressedProfileId == profile.id

        return Button(action: {
            pressedProfileId = profile.id
            AudioEngine.shared.loadProfile(profile.id, playPreview: true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                pressedProfileId = nil
            }
        }) {
            VStack(spacing: 3) {
                MechanicalKeycapView(
                    name: profile.name,
                    hexColor: profile.color,
                    size: 48,
                    isSelected: isSelected,
                    isPressed: isPressed,
                    showLabel: true
                )

                Text(profile.name)
                    .font(.system(size: 9.5, weight: isSelected ? .bold : .medium))
                    .foregroundColor(isSelected ? KlickPalette.lime : KlickPalette.lilac.opacity(0.85))
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .focusable(false)
    }

    // MARK: - Right Column: Active Switch Card
    private var activeSwitchCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                MechanicalKeycapView(
                    hexColor: currentProfile.color,
                    size: 44,
                    isSelected: false,
                    isPressed: false
                )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(currentProfile.name)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(KlickPalette.milk)

                        Text(currentProfile.feel.uppercased())
                            .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(KlickPalette.lime.opacity(0.18))
                            .foregroundColor(KlickPalette.lime)
                            .cornerRadius(4)
                    }

                    Text(currentProfile.blurb)
                        .font(.system(size: 11))
                        .foregroundColor(KlickPalette.lilac.opacity(0.75))
                        .lineLimit(2)
                }

                Spacer()
            }

            // Audible Sample Button
            Button(action: {
                AudioEngine.shared.playSample()
            }) {
                Label("Play Sample", systemImage: "play.fill")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(KlickButtonStyle(.primary, size: .large, fullWidth: true))
            .focusable(false)
        }
        .padding(12)
        .background(KlickPalette.plumPlate)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(KlickPalette.border, lineWidth: 1))
    }

    // MARK: - Right Column: Tone Pad & Volume
    private var toneSectionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tone Control")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(KlickPalette.lilac.opacity(0.8))
                Spacer()
                Text("Thock vs Clack")
                    .font(.system(size: 9.5))
                    .foregroundColor(KlickPalette.lilac.opacity(0.5))
            }

            TonePadView(
                toneX: Binding(get: { config.toneX }, set: { config.toneX = $0 }),
                toneY: Binding(get: { config.toneY }, set: { config.toneY = $0 }),
                onToneChange: { x, y in
                    AudioEngine.shared.setTone(x: x, y: y)
                }
            )
            .frame(height: 110)

            // Preset Buttons (none is highlighted when the pad is somewhere custom)
            KlickSegmented(
                Self.tonePresets.map { (id: $0.label, label: $0.label) },
                selection: Self.tonePresets.first {
                    abs(config.toneX - $0.x) < 0.05 && abs(config.toneY - $0.y) < 0.05
                }?.label
            ) { label in
                guard let preset = Self.tonePresets.first(where: { $0.label == label }) else { return }
                AudioEngine.shared.setTone(x: preset.x, y: preset.y)
                AudioEngine.shared.playSample()
            }

            // Isolated Instant-Response Volume Slider
            VolumeSliderControlView()
        }
        .padding(12)
        .background(KlickPalette.plumPlate)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(KlickPalette.border, lineWidth: 1))
    }

    private static let tonePresets: [(label: String, x: Float, y: Float)] = [
        ("Thock", -0.85, -0.30), ("Creamy", -0.40, -0.70), ("Natural", 0.0, 0.0),
        ("Poppy", 0.35, 0.50), ("Clack", 0.85, 0.80),
    ]

    // MARK: - Right Column: Feature Toggles
    private var controlsFooter: some View {
        HStack(spacing: 6) {
            KlickToggle("Key-Up", isOn: config.isKeyUpEnabled) {
                config.isKeyUpEnabled.toggle()
            }
            .help("Also play a sound when keys are released")
            KlickToggle("Spatial", isOn: config.isSpatialEnabled) {
                config.isSpatialEnabled.toggle()
            }
            .help("Place each key's sound left or right, like a real keyboard")
            KlickToggle("Start at Login", isOn: config.launchAtLogin) {
                config.launchAtLogin.toggle()
            }
            .help("Open Klick automatically when you log in")

            Spacer()

            Button(action: {
                ConfigManager.shared.save()
                NSApplication.shared.terminate(nil)
            }) {
                Image(systemName: "power")
                    .font(.system(size: 12, weight: .semibold))
            }
            .buttonStyle(KlickButtonStyle(.quiet, size: .regular))
            .focusable(false)
            .help("Quit Klick")
            .accessibilityLabel("Quit Klick")
        }
    }

    // MARK: - Bottom Type Tester Strip
    private var typeTesterStrip: some View {
        HStack(spacing: 12) {
            Image(systemName: "keyboard")
                .font(.system(size: 13))
                .foregroundColor(KlickPalette.lilac.opacity(0.6))

            TextField("Type here to test mechanical acoustic feedback in real time...", text: $testInput)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5, design: .monospaced))
                .foregroundColor(KlickPalette.milk)
                .onChange(of: testInput) { _ in
                    // The global event tap already plays keys typed here; only fall back
                    // to a direct sound when it isn't running (e.g. no Accessibility access).
                    guard !InputMonitor.shared.isListening else { return }
                    AudioEngine.shared.playKey(keyCode: 49, isUp: false)
                    DispatchQueue.global().asyncAfter(deadline: .now() + 0.08) {
                        AudioEngine.shared.playKey(keyCode: 49, isUp: true)
                    }
                }

            if !testInput.isEmpty {
                Button("Clear") { testInput = "" }
                    .buttonStyle(KlickButtonStyle(.quiet, size: .small))
                    .focusable(false)
            }

            Button(action: { showCustomSounds = true }) {
                Label("Custom Sounds", systemImage: "waveform")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(KlickButtonStyle(.secondary))
            .focusable(false)
        }
    }
}
