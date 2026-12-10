import SwiftUI
import AppKit

/// Shape tokens shared across cards, rows, inputs, and stadium controls.
enum Radius {
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 22
    static let pill: CGFloat = 999
}

/// Adaptive Luminous Design Language palette.
///
/// Surfaces, borders, and typography adapt dynamically between the dark
/// obsidian-indigo palette and the light Luminous Mist palette via
/// `NSColor(name:dynamicProvider:)` so every view maintains WCAG AA contrast
/// in Dark, Light, and System appearances.
enum Brand {
    static let bg = Color.adaptive(dark: 0x070B14, light: 0xEDF3F5)
    static let surface = Color.adaptive(dark: 0x0E1424, light: 0xFFFFFF)
    static let surfaceWarm = Color.adaptive(dark: 0x131B2E, light: 0xF2F6FA)
    static let surfaceRaised = Color.adaptive(dark: 0x1B2540, light: 0xE6EFFC)
    static let surfaceHover = Color.adaptive(dark: 0x222F50, light: 0xEEF3FC)

    static let fg = Color.adaptive(dark: 0xF4F7FC, light: 0x121217)
    static let fg2 = Color.adaptive(dark: 0xD8E0F0, light: 0x2A3142)
    static let muted = Color.adaptive(dark: 0x8E9BB8, light: 0x556076)
    static let meta = Color.adaptive(dark: 0x8592B0, light: 0x626E84)

    static let border = Color.adaptive(
        dark: NSColor(hex: 0xA9A8FF, alpha: 0.14),
        light: NSColor(hex: 0x182969, alpha: 0.10)
    )
    static let borderSoft = Color.adaptive(
        dark: NSColor(hex: 0xA9A8FF, alpha: 0.07),
        light: NSColor(hex: 0x182969, alpha: 0.06)
    )
    static let cardHighlight = Color.adaptive(
        dark: NSColor(hex: 0xA9A8FF, alpha: 0.12),
        light: NSColor(hex: 0xFFFFFF, alpha: 0.90)
    )
    static let cardShadow = Color.adaptive(
        dark: NSColor(hex: 0x000000, alpha: 0.34),
        light: NSColor(hex: 0x182969, alpha: 0.08)
    )

    /// Active hue-shifted accent tokens read synchronously from `AppTheme`.
    static var accent: Color { AppTheme.current.accent }
    static var accentMid: Color { AppTheme.current.accentMid }
    static var accentHi: Color { AppTheme.current.accentHi }
    static var accentSoft: Color { AppTheme.current.accentSoft }
    static var accentInk: Color { AppTheme.current.accentInk }
    static var accentGradient: LinearGradient { AppTheme.current.accentGradient }
    static var buttonGradient: LinearGradient { AppTheme.current.buttonGradient }
    static var buttonForeground: Color { AppTheme.current.buttonForeground }
    static var accentGlow: Color { AppTheme.current.accentGlow }
    static var onAccent: Color { AppTheme.current.onAccent }

    static let success = Color.adaptive(dark: 0x22C55E, light: 0x0E8A44)
    static let warn = Color.adaptive(dark: 0xF5B700, light: 0xB87A00)
    static let danger = Color.adaptive(dark: 0xF25C62, light: 0xD12F35)

    static let mono = Font.system(.body, design: .monospaced)
    static func monoSized(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

// MARK: - Appearance mode

enum AppearanceMode: String, CaseIterable, Identifiable {
    case dark, light, system

    var id: String { rawValue }

    var label: String {
        switch self {
        case .dark: return "Dark"
        case .light: return "Light"
        case .system: return "System"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}

// MARK: - Hue-shifted Luminous accent ramps

/// Selectable hue-shifted energy ramps. Rather than linearly tinting a single
/// hex (which produces chalky pale stops), each family shifts into a hand-tuned
/// neighboring hue as luminance rises.
enum AccentTheme: String, CaseIterable, Identifiable {
    case blue, violet, green, pink, amber

    var id: String { rawValue }

    var label: String {
        switch self {
        case .blue: return "Blue"
        case .violet: return "Violet"
        case .green: return "Mint"
        case .pink: return "Coral"
        case .amber: return "Gold"
        }
    }

    /// Core identity hue.
    var accent: Color {
        switch self {
        case .blue: return Color(hex: 0x3186FF)
        case .violet: return Color(hex: 0x7573FF)
        case .green: return Color(hex: 0x01AF57)
        case .pink: return Color(hex: 0xFC423F)
        case .amber: return Color(hex: 0xF5B700)
        }
    }

    /// Mid-luminance transition stop.
    var accentMid: Color {
        switch self {
        case .blue: return Color(hex: 0x7C9BFF)
        case .violet: return Color(hex: 0x7599FE)
        case .green: return Color(hex: 0x4FC0C3)
        case .pink: return Color(hex: 0xFE577D)
        case .amber: return Color(hex: 0xFFBF71)
        }
    }

    /// High-luminance hue-shifted counterpart (gradient terminus, glow, halo).
    var accentHi: Color {
        switch self {
        case .blue: return Color(hex: 0xA9A8FF)
        case .violet: return Color(hex: 0x76B2FF)
        case .green: return Color(hex: 0x79C8FF)
        case .pink: return Color(hex: 0xFF63A1)
        case .amber: return Color(hex: 0xFFB6E8)
        }
    }

    /// Soft intersection / third-hue tint.
    var accentSoft: Color {
        switch self {
        case .blue: return Color(hex: 0x84A2FF)
        case .violet: return Color(hex: 0x9BB8FF)
        case .green: return Color(hex: 0x3CC9EC)
        case .pink: return Color(hex: 0xFF85B8)
        case .amber: return Color(hex: 0xFFD08A)
        }
    }

    /// Adaptive ink color for small links, inline code, and mono slugs.
    /// Light-mode stops pass >= 4.5:1 on both `#FFFFFF` and `#E6EFFC` surfaces.
    var accentInk: Color {
        switch self {
        case .blue: return Color.adaptive(dark: 0x84A2FF, light: 0x1D65D8)
        case .violet: return Color.adaptive(dark: 0x9BB8FF, light: 0x5552E0)
        case .green: return Color.adaptive(dark: 0x3CC9EC, light: 0x00733B)
        case .pink: return Color.adaptive(dark: 0xFF85B8, light: 0xBE203A)
        case .amber: return Color.adaptive(dark: 0xFFD08A, light: 0x855800)
        }
    }

    /// Holds core saturation through ~45%, then hue-shifts cleanly through mid to hi.
    var accentGradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: accent, location: 0.0),
                .init(color: accent, location: 0.45),
                .init(color: accentMid, location: 0.74),
                .init(color: accentHi, location: 1.0),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Hue-shifted gradient for filled primary pill buttons tuned so every
    /// stop passes >= 4.5:1 WCAG AA contrast against `buttonForeground`.
    var buttonGradient: LinearGradient {
        let stops: [Color]
        switch self {
        case .blue:
            stops = [Color(hex: 0x1D67E8), Color(hex: 0x3465E6), Color(hex: 0x5558DF)]
        case .violet:
            stops = [Color(hex: 0x514CE3), Color(hex: 0x4D60E5), Color(hex: 0x3A6EDF)]
        case .green:
            stops = [Color(hex: 0x007D40), Color(hex: 0x007C69), Color(hex: 0x007891)]
        case .pink:
            stops = [Color(hex: 0xC82337), Color(hex: 0xC62755), Color(hex: 0xB52B75)]
        case .amber:
            stops = [Color(hex: 0xF2B400), Color(hex: 0xFFBE66), Color(hex: 0xFFA8DC)]
        }
        return LinearGradient(
            colors: stops,
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    /// High-contrast label ink on top of `buttonGradient`. Pure white for cool
    /// and coral ramps; deep obsidian ink for bright luminous Gold (>10:1).
    var buttonForeground: Color {
        switch self {
        case .amber: return Color(hex: 0x121217)
        default: return .white
        }
    }

    /// Feathered outer bloom color for focus rings and thinking states.
    var accentGlow: Color { accentHi }

    /// High-contrast foreground glyph ink on top of a filled accent surface.
    var onAccent: Color { buttonForeground }

    /// Atmospheric pair used by `LumenWash`. Light mode uses luminous pastel
    /// washes; dark mode uses restrained deep-luminous glows.
    var washColors: (primary: Color, secondary: Color) {
        switch self {
        case .blue:
            return (
                Color.adaptive(dark: NSColor(hex: 0x3186FF, alpha: 0.16), light: NSColor(hex: 0xC8D6FD, alpha: 0.65)),
                Color.adaptive(dark: NSColor(hex: 0xA9A8FF, alpha: 0.12), light: NSColor(hex: 0xD8EDE6, alpha: 0.60))
            )
        case .violet:
            return (
                Color.adaptive(dark: NSColor(hex: 0x7573FF, alpha: 0.16), light: NSColor(hex: 0xD5D4FF, alpha: 0.65)),
                Color.adaptive(dark: NSColor(hex: 0x76B2FF, alpha: 0.12), light: NSColor(hex: 0xCBE7FF, alpha: 0.60))
            )
        case .green:
            return (
                Color.adaptive(dark: NSColor(hex: 0x01AF57, alpha: 0.15), light: NSColor(hex: 0xD8EDE6, alpha: 0.72)),
                Color.adaptive(dark: NSColor(hex: 0x79C8FF, alpha: 0.12), light: NSColor(hex: 0xCFEFFF, alpha: 0.60))
            )
        case .pink:
            return (
                Color.adaptive(dark: NSColor(hex: 0xFC423F, alpha: 0.14), light: NSColor(hex: 0xFFDCEF, alpha: 0.65)),
                Color.adaptive(dark: NSColor(hex: 0xFF63A1, alpha: 0.11), light: NSColor(hex: 0xFFE6DC, alpha: 0.55))
            )
        case .amber:
            return (
                Color.adaptive(dark: NSColor(hex: 0xF5B700, alpha: 0.13), light: NSColor(hex: 0xFFECC7, alpha: 0.70)),
                Color.adaptive(dark: NSColor(hex: 0xFFB6E8, alpha: 0.11), light: NSColor(hex: 0xFFDCEF, alpha: 0.55))
            )
        }
    }
}

/// Holds the live accent so `Brand.accent` can read it synchronously from
/// anywhere. Mutated only by `ThemeManager`.
enum AppTheme {
    static var current: AccentTheme = .blue
}

/// Persists the user's accent and appearance choices and republishes on change
/// so SwiftUI updates the palette-dependent view tree.
@MainActor
final class ThemeManager: ObservableObject {
    private static let accentKey = "accentTheme"
    private static let appearanceKey = "appearanceMode"
    private let defaults: UserDefaults

    @Published var accent: AccentTheme {
        didSet {
            AppTheme.current = accent
            defaults.set(accent.rawValue, forKey: Self.accentKey)
        }
    }

    @Published var appearance: AppearanceMode {
        didSet {
            defaults.set(appearance.rawValue, forKey: Self.appearanceKey)
        }
    }

    init(demo: Bool = false) {
        let defaults = DemoDefaults.store(isDemo: demo)
        self.defaults = defaults
        let rawAccent = defaults.string(forKey: Self.accentKey)
        let theme = rawAccent.flatMap(AccentTheme.init(rawValue:)) ?? .blue
        accent = theme
        AppTheme.current = theme

        let rawAppearance = defaults.string(forKey: Self.appearanceKey)
        appearance = rawAppearance.flatMap(AppearanceMode.init(rawValue:)) ?? .dark
    }
}

// MARK: - Color helpers

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(srgbRed: r, green: g, blue: b, alpha: alpha)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }

    static func adaptive(dark: UInt32, light: UInt32) -> Color {
        adaptive(dark: NSColor(hex: dark), light: NSColor(hex: light))
    }

    static func adaptive(dark: NSColor, light: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        })
    }
}

// MARK: - Reusable styles

/// Elevated Luminous card with continuous corners, hairline specular rim,
/// and soft depth shadow.
struct Card<Content: View>: View {
    var padding: CGFloat = 20
    var cornerRadius: CGFloat = 20
    @ViewBuilder var content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .padding(padding)
            .background(Brand.surface)
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [Brand.cardHighlight, Brand.border],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
            )
            .clipShape(shape)
            .shadow(color: Brand.cardShadow, radius: 18, y: 6)
    }
}

/// Primary stadium pill CTA with hue-shifted Luminous energy fill.
struct PrimaryButtonStyle: ButtonStyle {
    var tint: Color? = nil
    var fg: Color? = nil
    var compact: Bool = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        PrimaryButtonBody(
            configuration: configuration,
            tint: tint,
            fg: fg,
            compact: compact,
            isEnabled: isEnabled
        )
    }
}

private struct PrimaryButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let tint: Color?
    let fg: Color?
    let compact: Bool
    let isEnabled: Bool
    @State private var hovering = false

    var body: some View {
        let useGradient = tint == nil
        configuration.label
            .font(.system(size: compact ? 12.5 : 13.5, weight: .semibold))
            .padding(.horizontal, compact ? 14 : 18)
            .padding(.vertical, compact ? 7 : 9)
            .background {
                if useGradient {
                    Capsule().fill(Brand.buttonGradient)
                } else {
                    Capsule().fill(tint ?? Brand.accent)
                }
            }
            .overlay(
                Capsule().strokeBorder(
                    Color.white.opacity(hovering && isEnabled ? 0.28 : 0.14),
                    lineWidth: 1
                )
            )
            .foregroundStyle(fg ?? (useGradient ? AppTheme.current.buttonForeground : Brand.onAccent))
            .opacity(!isEnabled ? 0.42 : configuration.isPressed ? 0.86 : 1)
            .shadow(
                color: isEnabled
                    ? (tint ?? Brand.accent).opacity(hovering ? 0.34 : 0.18)
                    : .clear,
                radius: hovering ? 12 : 8,
                y: 3
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.15), value: hovering)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
            .contentShape(Capsule())
            .onHover { hovering = $0 }
    }
}

/// Quiet stadium pill ghost button with subtle surface lift on hover.
struct GhostButtonStyle: ButtonStyle {
    var compact: Bool = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        GhostButtonBody(configuration: configuration, compact: compact, isEnabled: isEnabled)
    }
}

private struct GhostButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let compact: Bool
    let isEnabled: Bool
    @State private var hovering = false

    var body: some View {
        configuration.label
            .font(.system(size: compact ? 12 : 13, weight: .medium))
            .padding(.horizontal, compact ? 12 : 15)
            .padding(.vertical, compact ? 7 : 8.5)
            .foregroundStyle(isEnabled ? Brand.fg : Brand.fg.opacity(0.38))
            .background(
                Capsule().fill(
                    !isEnabled
                        ? Color.clear
                        : configuration.isPressed
                            ? Brand.surfaceRaised
                            : hovering
                                ? Brand.surfaceWarm
                                : Brand.surface.opacity(0.6)
                )
            )
            .overlay(
                Capsule().strokeBorder(
                    isEnabled
                        ? (hovering ? Brand.accent.opacity(0.35) : Brand.border)
                        : Brand.borderSoft,
                    lineWidth: 1
                )
            )
            .clipShape(Capsule())
            .animation(.easeOut(duration: 0.14), value: hovering)
            .contentShape(Capsule())
            .onHover { hovering = $0 }
    }
}

/// Plain row button: dims gently while pressed so mouse and keyboard
/// activation both read.
struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.76 : 1.0)
            .contentShape(Rectangle())
    }
}

/// Stadium pill label with optional glowing indicator dot.
struct Pill: View {
    let text: String
    var dot: Color? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let dot {
                Circle()
                    .fill(dot)
                    .frame(width: 6, height: 6)
                    .shadow(color: dot.opacity(0.55), radius: 3)
            }
            Text(text)
                .font(Brand.monoSized(11, weight: .medium))
                .foregroundStyle(Brand.fg2)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Brand.surfaceWarm)
        .overlay(Capsule().strokeBorder(Brand.border, lineWidth: 1))
        .clipShape(Capsule())
    }
}
