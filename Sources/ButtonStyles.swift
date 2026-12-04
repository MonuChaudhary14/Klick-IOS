import SwiftUI

// MARK: - Shared control styles
//
// One button system for the whole app so every control has the same shape, height and
// feedback (hover, press, disabled), in every theme.

public enum KlickButtonKind {
    /// Accent fill: the main action in an area ("Play Sample", "Sound On").
    case primary
    /// Surface fill with a hairline: ordinary actions ("Quit", "Custom Sounds").
    case secondary
    /// No fill until hovered: low-emphasis actions inside lists ("Clear", "Rename").
    case quiet
    /// Like secondary, but the label turns red on hover: destructive actions ("Delete").
    case destructive
}

public enum KlickButtonSize {
    case small, regular, large

    var height: CGFloat { switch self { case .small: return 24; case .regular: return 28; case .large: return 34 } }
    var font: CGFloat { switch self { case .small: return 10.5; case .regular: return 11.5; case .large: return 12.5 } }
    var hPad: CGFloat { switch self { case .small: return 9; case .regular: return 12; case .large: return 16 } }
    var radius: CGFloat { switch self { case .small: return 7; case .regular: return 8; case .large: return 10 } }
}

public struct KlickButtonStyle: ButtonStyle {
    var kind: KlickButtonKind = .secondary
    var size: KlickButtonSize = .regular
    var fullWidth = false

    public init(_ kind: KlickButtonKind = .secondary, size: KlickButtonSize = .regular, fullWidth: Bool = false) {
        self.kind = kind
        self.size = size
        self.fullWidth = fullWidth
    }

    public func makeBody(configuration: Configuration) -> some View {
        KlickButtonBody(configuration: configuration, kind: kind, size: size, fullWidth: fullWidth)
    }
}

private struct KlickButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let kind: KlickButtonKind
    let size: KlickButtonSize
    let fullWidth: Bool

    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: size.radius, style: .continuous) }
    private var active: Bool { isHovered && isEnabled }

    private var foreground: Color {
        switch kind {
        case .primary: return KlickPalette.limeText
        case .secondary: return KlickPalette.milk.opacity(active ? 1 : 0.88)
        case .quiet: return active ? KlickPalette.milk : KlickPalette.lilac
        case .destructive: return active ? KlickPalette.danger : KlickPalette.milk.opacity(0.88)
        }
    }

    private var fill: Color {
        switch kind {
        case .primary: return KlickPalette.lime
        case .secondary, .destructive: return active ? KlickPalette.plumPlate : KlickPalette.plumInput
        case .quiet: return active ? KlickPalette.lilac.opacity(0.12) : .clear
        }
    }

    private var stroke: Color {
        switch kind {
        case .primary: return Color.black.opacity(0.12)
        case .secondary: return active ? KlickPalette.lilac.opacity(0.4) : KlickPalette.border
        case .destructive: return active ? KlickPalette.danger.opacity(0.6) : KlickPalette.border
        case .quiet: return .clear
        }
    }

    var body: some View {
        configuration.label
            .font(.system(size: size.font, weight: .semibold))
            .lineLimit(1)
            .foregroundColor(foreground)
            .padding(.horizontal, size.hPad)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .frame(height: size.height)
            .background(
                shape.fill(fill)
                    .overlay(
                        // Soft top highlight gives the accent buttons some depth.
                        shape.fill(LinearGradient(colors: [Color.white.opacity(0.22), .clear],
                                                  startPoint: .top, endPoint: .center))
                            .opacity(kind == .primary ? 1 : 0)
                    )
            )
            .overlay(shape.strokeBorder(stroke, lineWidth: 1))
            .shadow(color: kind == .primary ? KlickPalette.lime.opacity(active ? 0.35 : 0.2) : .clear,
                    radius: active ? 8 : 5, y: 2)
            .brightness(kind == .primary && active ? 0.04 : 0)
            .contentShape(shape)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(isEnabled ? 1 : 0.45)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.15), value: isHovered)
            .onHover { isHovered = $0 }
    }
}

// MARK: - Toggle pill

/// A pill containing a small switch and a label. On and off share one shape, so the
/// state reads from the switch, not from a change of button style.
public struct KlickToggle: View {
    let label: String
    let isOn: Bool
    let action: () -> Void
    @State private var isHovered = false

    public init(_ label: String, isOn: Bool, action: @escaping () -> Void) {
        self.label = label
        self.isOn = isOn
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                ZStack(alignment: isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(isOn ? KlickPalette.lime : KlickPalette.lilac.opacity(0.25))
                    Circle()
                        .fill(isOn ? KlickPalette.limeText : KlickPalette.milk.opacity(0.9))
                        .padding(2)
                        .shadow(color: .black.opacity(0.2), radius: 1, y: 0.5)
                }
                .frame(width: 22, height: 13)

                Text(label)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(isOn ? KlickPalette.milk : KlickPalette.lilac.opacity(0.85))
                    .lineLimit(1)
                    .fixedSize()
            }
            .padding(.leading, 7)
            .padding(.trailing, 10)
            .frame(height: 28)
            .background(
                Capsule().fill(isHovered ? KlickPalette.plumPlate : KlickPalette.plumInput)
            )
            .overlay(Capsule().strokeBorder(isHovered ? KlickPalette.lilac.opacity(0.4) : KlickPalette.border, lineWidth: 1))
            .contentShape(Capsule())
            .animation(.easeOut(duration: 0.15), value: isOn)
            .animation(.easeOut(duration: 0.15), value: isHovered)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

// MARK: - Segmented control

/// A single tray with equal-width segments; the selected one is raised in the accent colour
/// and slides between segments. `selection` may match no segment (e.g. a custom tone).
public struct KlickSegmented<ID: Hashable>: View {
    let items: [(id: ID, label: String)]
    let selection: ID?
    let equalWidths: Bool
    let onSelect: (ID) -> Void
    @Namespace private var highlight

    public init(_ items: [(id: ID, label: String)], selection: ID?, equalWidths: Bool = true, onSelect: @escaping (ID) -> Void) {
        self.items = items
        self.selection = selection
        self.equalWidths = equalWidths
        self.onSelect = onSelect
    }

    public var body: some View {
        HStack(spacing: 2) {
            ForEach(items, id: \.id) { item in
                SegmentButton(
                    label: item.label,
                    isSelected: item.id == selection,
                    equalWidth: equalWidths,
                    namespace: highlight
                ) { onSelect(item.id) }
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(KlickPalette.plumDark))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(KlickPalette.border, lineWidth: 1))
        .animation(.spring(response: 0.28, dampingFraction: 0.85), value: selection)
    }
}

private struct SegmentButton: View {
    let label: String
    let isSelected: Bool
    let equalWidth: Bool
    let namespace: Namespace.ID
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 10.5, weight: isSelected ? .bold : .semibold))
                .lineLimit(1)
                .fixedSize(horizontal: !equalWidth, vertical: false)
                .foregroundColor(isSelected ? KlickPalette.limeText
                                 : (isHovered ? KlickPalette.milk : KlickPalette.lilac.opacity(0.9)))
                .padding(.horizontal, 9)
                .frame(maxWidth: equalWidth ? .infinity : nil)
                .frame(height: 22)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(KlickPalette.lime)
                            .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
                            .matchedGeometryEffect(id: "highlight", in: namespace)
                    } else if isHovered {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(KlickPalette.lilac.opacity(0.1))
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
