import SwiftUI
import AppKit

/// A colour theme. Roles match `KlickPalette`:
/// plumDark = deepest background, plum = main background, plumPlate = raised surface,
/// plumInput = input wells / recessed cards, milk = primary text, lilac = muted text,
/// lime = accent, limeText = text on the accent, danger = errors and destructive actions.
public struct AppTheme: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let isLight: Bool
    public let plumDark: String
    public let plum: String
    public let plumPlate: String
    public let plumInput: String
    public let milk: String
    public let lilac: String
    public let lime: String
    public let limeText: String
    public let danger: String
    /// Opacity of the muted colour used for hairline borders.
    public let borderOpacity: Double

    public static let defaultId = "plum"

    public static let all: [AppTheme] = [
        AppTheme(id: "plum", name: "Plum", isLight: false,
                 plumDark: "#140D26", plum: "#1B1230", plumPlate: "#291C47", plumInput: "#18102B",
                 milk: "#F5F1FF", lilac: "#C9B8FA", lime: "#D6F74C", limeText: "#1B1230",
                 danger: "#FF8A8A", borderOpacity: 0.14),
        AppTheme(id: "midnight", name: "Midnight", isLight: false,
                 plumDark: "#070D1A", plum: "#0C1426", plumPlate: "#121D35", plumInput: "#0A1222",
                 milk: "#F2F7FF", lilac: "#9FB3D9", lime: "#4FD1E8", limeText: "#04212A",
                 danger: "#FF8A8A", borderOpacity: 0.14),
        AppTheme(id: "forest", name: "Forest", isLight: false,
                 plumDark: "#0A140F", plum: "#0F1C15", plumPlate: "#15271D", plumInput: "#0B1610",
                 milk: "#F3F8F2", lilac: "#A9C4B2", lime: "#F2C14E", limeText: "#2A1E00",
                 danger: "#FF8A8A", borderOpacity: 0.14),
        AppTheme(id: "ember", name: "Ember", isLight: false,
                 plumDark: "#120D0B", plum: "#1A1411", plumPlate: "#241B17", plumInput: "#140F0C",
                 milk: "#FFF6F0", lilac: "#D3B8A8", lime: "#FF8A3D", limeText: "#2B1200",
                 danger: "#FF8A8A", borderOpacity: 0.14),
        AppTheme(id: "graphite", name: "Graphite", isLight: false,
                 plumDark: "#0E0F11", plum: "#16181B", plumPlate: "#1E2125", plumInput: "#121417",
                 milk: "#F4F6F8", lilac: "#A7AFBA", lime: "#7CB8FF", limeText: "#061A33",
                 danger: "#FF8A8A", borderOpacity: 0.14),
        AppTheme(id: "rose", name: "Rose", isLight: false,
                 plumDark: "#170A10", plum: "#211018", plumPlate: "#2C1520", plumInput: "#1A0C13",
                 milk: "#FFF3F8", lilac: "#D9AFC3", lime: "#FF7EB6", limeText: "#3A0A20",
                 danger: "#FF8A8A", borderOpacity: 0.14),
        AppTheme(id: "paper", name: "Paper", isLight: true,
                 plumDark: "#E9E4DA", plum: "#F6F2EA", plumPlate: "#FFFDF8", plumInput: "#EFE9DE",
                 milk: "#1F1A14", lilac: "#6B5F52", lime: "#2F6F5E", limeText: "#FFFFFF",
                 danger: "#B3261E", borderOpacity: 0.25),
    ]

    /// The theme with this id, or the default (Plum).
    public static func find(_ id: String) -> AppTheme {
        all.first { $0.id == id } ?? all[0]
    }

    /// The window/system appearance matching this theme (for text fields, menus, scroll bars).
    public var appearance: NSAppearance? {
        NSAppearance(named: isLight ? .aqua : .darkAqua)
    }

    /// Main background as an NSColor, for the window behind the SwiftUI content.
    public var windowBackground: NSColor {
        NSColor(Color(hex: plum))
    }
}

// MARK: - Theme picker

/// Small round button in the top bar that opens a popover of theme cards.
struct ThemePickerButton: View {
    @ObservedObject private var config = ConfigManager.shared
    /// Owned by the parent: the main content is rebuilt on a theme change, and keeping this
    /// state outside it lets the popover stay open while trying themes.
    @Binding var showPicker: Bool
    @State private var isHovered = false

    var body: some View {
        let theme = AppTheme.find(config.theme)
        Button(action: { showPicker.toggle() }) {
            ZStack {
                Circle().fill(isHovered || showPicker ? KlickPalette.plumPlate : KlickPalette.plumInput)
                Circle()
                    .fill(AngularGradient(colors: [Color(hex: theme.lime), Color(hex: theme.lilac), Color(hex: theme.lime)],
                                          center: .center))
                    .frame(width: 14, height: 14)
            }
            .frame(width: 28, height: 28)
            .overlay(Circle().strokeBorder(isHovered || showPicker ? KlickPalette.lilac.opacity(0.4) : KlickPalette.border,
                                           lineWidth: 1))
            .contentShape(Circle())
            .animation(.easeOut(duration: 0.15), value: isHovered)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
        .help("Theme")
        .accessibilityLabel("Theme: \(theme.name)")
        .popover(isPresented: $showPicker, arrowEdge: .bottom) {
            ThemePickerGrid()
        }
    }
}

struct ThemePickerGrid: View {
    @ObservedObject private var config = ConfigManager.shared

    private let columns = [GridItem(.fixed(118), spacing: 10), GridItem(.fixed(118), spacing: 10)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Theme")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(KlickPalette.milk)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(AppTheme.all) { theme in
                    ThemeCard(theme: theme, isCurrent: theme.id == config.theme) {
                        config.theme = theme.id
                    }
                }
            }
        }
        .padding(14)
        .background(KlickPalette.plum)
    }
}

/// A mini preview of a theme: background, surface strip, accent dot and sample text.
private struct ThemeCard: View {
    let theme: AppTheme
    let isCurrent: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 6).fill(Color(hex: theme.plum))
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 5) {
                            Circle().fill(Color(hex: theme.lime)).frame(width: 8, height: 8)
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color(hex: theme.milk))
                                .frame(width: 38, height: 4)
                        }
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(hex: theme.lilac).opacity(0.8))
                            .frame(width: 60, height: 3)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color(hex: theme.plumPlate))
                            .frame(height: 12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 3)
                                    .stroke(Color(hex: theme.lilac).opacity(theme.borderOpacity), lineWidth: 1)
                            )
                    }
                    .padding(8)
                }
                .frame(height: 56)

                Text(theme.name)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(isCurrent ? KlickPalette.lime : KlickPalette.milk)
            }
            .padding(6)
            .background(KlickPalette.plumInput)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isCurrent ? KlickPalette.lime : KlickPalette.border, lineWidth: isCurrent ? 2 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .accessibilityLabel(theme.name)
        .accessibilityAddTraits(isCurrent ? [.isSelected] : [])
    }
}
