import SwiftUI
import AppKit
import SkillsRegistryCore

/// Posts VoiceOver announcements. SwiftUI has no announcement API, so the
/// toast and section switches go through NSAccessibility directly.
enum AccessibilityAnnouncer {
    /// - Parameter priority: `.high` interrupts current speech (errors);
    ///   `.medium` waits its turn (confirmations, navigation).
    static func post(_ message: String, priority: NSAccessibilityPriorityLevel = .medium) {
        let text = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        // Priority has to be an NSNumber. A raw Swift integer does not bridge
        // into the announcement userInfo VoiceOver actually reads.
        NSAccessibility.post(
            element: NSApplication.shared,
            notification: .announcementRequested,
            userInfo: [
                .announcement: text,
                .priority: NSNumber(value: priority.rawValue),
            ])
    }
}

// MARK: - Brand logo & wordmark

/// Renders the bundled transparent Luminous `AppLogo.png` cleanly without a
/// boxed background, falling back to a luminous gradient symbol if missing.
struct AppLogoView: View {
    var size: CGFloat = 24

    private static let cachedImage: NSImage? = {
        if let url = Bundle.module.url(forResource: "AppLogo", withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            return img
        }
        if let url = Bundle.main.url(forResource: "AppLogo", withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            return img
        }
        return nil
    }()

    var body: some View {
        if let img = Self.cachedImage {
            Image(nsImage: img)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFit()
                .frame(width: size, height: size)
        } else {
            Image(systemName: "square.stack.3d.up.fill")
                .font(.system(size: size * 0.78, weight: .semibold))
                .foregroundStyle(Brand.accentGradient)
                .frame(width: size, height: size)
        }
    }
}

/// The wordmark used across the app.
struct Wordmark: View {
    var size: CGFloat = 17

    var body: some View {
        HStack(spacing: 9) {
            AppLogoView(size: size * 1.45)
            Text("Skills Registry")
                .font(.system(size: size, weight: .semibold))
                .tracking(-0.2)
                .foregroundStyle(Brand.fg)
        }
    }
}

// MARK: - Luminous atmosphere & thinking state

/// Barely-there atmospheric radial wash behind heroes, headers, empty states,
/// and sidebar tops. Never obscures or competes with foreground typography.
struct LumenWash: View {
    enum Placement { case top, center, bottomTrailing }
    var placement: Placement = .top
    var intensity: Double = 1.0

    var body: some View {
        let colors = AppTheme.current.washColors
        GeometryReader { geo in
            let w = max(geo.size.width, 200)
            let h = max(geo.size.height, 200)
            let centers: (UnitPoint, UnitPoint) = {
                switch placement {
                case .top: return (UnitPoint(x: 0.25, y: 0.0), UnitPoint(x: 0.85, y: 0.12))
                case .center: return (UnitPoint(x: 0.45, y: 0.42), UnitPoint(x: 0.62, y: 0.56))
                case .bottomTrailing: return (UnitPoint(x: 0.78, y: 0.85), UnitPoint(x: 0.35, y: 0.92))
                }
            }()
            ZStack {
                RadialGradient(
                    colors: [colors.primary.opacity(intensity), .clear],
                    center: centers.0,
                    startRadius: 4,
                    endRadius: max(w, h) * 0.68
                )
                RadialGradient(
                    colors: [colors.secondary.opacity(intensity * 0.85), .clear],
                    center: centers.1,
                    startRadius: 4,
                    endRadius: max(w, h) * 0.58
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Calm bioluminescent pulsing orb for full-pane loading states.
/// Honors Reduce Motion by holding a static luminous halo.
struct LumenThinkingOrb: View {
    var size: CGFloat = 44
    var label: String? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathing = false

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Brand.accentHi.opacity(0.65),
                                Brand.accentMid.opacity(0.32),
                                Brand.accent.opacity(0.12),
                                .clear,
                            ],
                            center: .center,
                            startRadius: 2,
                            endRadius: size * 0.95
                        )
                    )
                    .frame(width: size * 1.9, height: size * 1.9)
                    .blur(radius: breathing ? 12 : 8)
                    .scaleEffect(breathing ? 1.09 : 0.96)
                    .opacity(breathing ? 0.95 : 0.72)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.92),
                                Brand.accentHi,
                                Brand.accent,
                            ],
                            center: UnitPoint(x: 0.38, y: 0.34),
                            startRadius: 1,
                            endRadius: size * 0.55
                        )
                    )
                    .frame(width: size * 0.52, height: size * 0.52)
                    .shadow(color: Brand.accentGlow.opacity(0.55), radius: 10)
                    .scaleEffect(breathing ? 1.05 : 0.98)
            }
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 3.0).repeatForever(autoreverses: true)) {
                    breathing = true
                }
            }
            .accessibilityHidden(true)

            if let label {
                Text(label)
                    .font(Brand.monoSized(12))
                    .foregroundStyle(Brand.muted)
            }
        }
    }
}

// MARK: - Accessible list row

/// Inset continuous-rounded list row button with calm luminous selection,
/// hover lift, and a delicate leading accent indicator pill.
struct ListRowButton<Label: View>: View {
    var selected: Bool
    var hint: String
    var identifier: String
    /// Demo-only (`--demo-hover`). Production passes false; a real pointer
    /// sets `hovering` instead.
    var previewHover: Bool = false
    var action: () -> Void
    @ViewBuilder var label: () -> Label

    @State private var hovering = false
    @FocusState private var focused: Bool

    private var highlighted: Bool { hovering || focused || previewHover }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        Button(action: action) {
            label()
                .padding(.leading, 16)
                .padding(.trailing, 14)
                .padding(.vertical, 11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(shape.fill(fill))
                .overlay(
                    shape.strokeBorder(borderColor, lineWidth: 1)
                )
                .overlay(alignment: .leading) {
                    if selected || highlighted {
                        Capsule()
                            .fill(Brand.accentGradient)
                            .frame(width: 3, height: selected ? 20 : 14)
                            .padding(.leading, 5)
                            .opacity(selected ? 1.0 : 0.65)
                            .accessibilityHidden(true)
                    }
                }
                .clipShape(shape)
                .contentShape(shape)
                .onHover { hovering = $0 }
        }
        .buttonStyle(RowButtonStyle())
        .padding(.horizontal, 10)
        .focused($focused)
        .accessibilityElement(children: .combine)
        .accessibilityHint(hint)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
        .animation(.easeOut(duration: 0.14), value: highlighted)
        .animation(.easeOut(duration: 0.16), value: selected)
    }

    private var fill: Color {
        if selected { return Brand.surfaceRaised }
        if highlighted { return Brand.surfaceHover }
        return .clear
    }

    private var borderColor: Color {
        if selected { return Brand.accent.opacity(0.28) }
        if highlighted { return Brand.borderSoft }
        return .clear
    }
}

// MARK: - Toast

struct ToastView: View {
    let item: ToastItem
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
                .accessibilityHidden(true)
            Text(item.message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Brand.fg)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 11)
        .background(Brand.surfaceRaised)
        .overlay(Capsule().strokeBorder(color.opacity(0.42), lineWidth: 1))
        .clipShape(Capsule())
        .shadow(color: Brand.cardShadow, radius: 20, y: 8)
        .frame(maxWidth: 460)
        .accessibilityElement(children: .combine)
    }

    private var icon: String {
        switch item.kind {
        case .ok: return "checkmark.circle.fill"
        case .error: return "exclamationmark.triangle.fill"
        case .info: return "info.circle.fill"
        }
    }

    private var color: Color {
        switch item.kind {
        case .ok: return Brand.success
        case .error: return Brand.danger
        case .info: return Brand.accent
        }
    }
}

extension View {
    func toastOverlay(_ toast: ToastItem?) -> some View {
        overlay(alignment: .bottom) {
            if let toast {
                ToastView(item: toast)
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .id(toast.id)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: toast?.id)
    }
}

// MARK: - Text inputs

extension View {
    /// Luminous rounded input container with hue-shifted gradient focus rim
    /// and soft feathered outer bloom while focused.
    func inputContainer(focused: Bool, cornerRadius: CGFloat = Radius.sm) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return self
            .background(Brand.surfaceWarm)
            .overlay {
                if focused {
                    shape.strokeBorder(Brand.accentGradient, lineWidth: 1.5)
                } else {
                    shape.strokeBorder(Brand.border, lineWidth: 1)
                }
            }
            .clipShape(shape)
            .shadow(color: focused ? Brand.accentGlow.opacity(0.28) : .clear, radius: 10)
            .animation(.easeOut(duration: 0.2), value: focused)
    }

    /// Stadium capsule container with luminous hue-shifted focus ring and bloom.
    func stadiumInputContainer(focused: Bool) -> some View {
        self
            .background(Brand.surfaceWarm)
            .overlay {
                if focused {
                    Capsule().strokeBorder(Brand.accentGradient, lineWidth: 1.5)
                } else {
                    Capsule().strokeBorder(Brand.border, lineWidth: 1)
                }
            }
            .clipShape(Capsule())
            .shadow(color: focused ? Brand.accentGlow.opacity(0.32) : .clear, radius: 10)
            .animation(.easeOut(duration: 0.2), value: focused)
    }
}

/// Shared Luminous stadium search/source field: leading icon, plain text
/// field, and clear button with a hue-shifted focus rim and soft bloom.
struct SearchField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    let focused: FocusState<Bool>.Binding
    var accessibilityID: String = ""
    var onSubmit: () -> Void = {}

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(focused.wrappedValue ? Brand.accent : Brand.muted)
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .foregroundStyle(Brand.fg)
                .focused(focused)
                .onSubmit(onSubmit)
                .accessibilityIdentifier(accessibilityID)
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain)
                    .foregroundStyle(Brand.meta)
                    .accessibilityLabel("Clear")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .stadiumInputContainer(focused: focused.wrappedValue)
    }
}

// MARK: - Luminous segmented capsule control

/// Reusable Luminous capsule segmented control replacing flat AppKit segmented
/// pickers. Renders a translucent capsule track with a soft raised active pill.
struct SegmentedPill<Selection: Hashable>: View {
    struct Option: Identifiable {
        let value: Selection
        let label: String
        let id: String
    }

    @Binding var selection: Selection
    let options: [Option]

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options) { option in
                SegmentedPillOptionButton(
                    label: option.label,
                    selected: selection == option.value,
                    accessibilityID: option.id
                ) {
                    withAnimation(.easeOut(duration: 0.16)) {
                        selection = option.value
                    }
                }
            }
        }
        .padding(3)
        .background(Brand.surfaceWarm)
        .overlay(Capsule().strokeBorder(Brand.border, lineWidth: 1))
        .clipShape(Capsule())
    }
}

private struct SegmentedPillOptionButton: View {
    let label: String
    let selected: Bool
    let accessibilityID: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 12, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? Brand.fg : (hovering ? Brand.fg2 : Brand.muted))
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(
                    Capsule().fill(
                        selected
                            ? Brand.surfaceRaised
                            : hovering
                                ? Brand.surfaceHover.opacity(0.6)
                                : Color.clear
                    )
                )
                .overlay(
                    Capsule().strokeBorder(
                        selected ? Brand.accent.opacity(0.32) : Color.clear,
                        lineWidth: 1
                    )
                )
                .shadow(color: selected ? Brand.cardShadow : .clear, radius: 4, y: 1)
                .contentShape(Capsule())
                .onHover { hovering = $0 }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(accessibilityID)
        .animation(.easeOut(duration: 0.14), value: hovering)
        .animation(.easeOut(duration: 0.16), value: selected)
    }
}

// MARK: - Misc

struct Eyebrow: View {
    let text: String
    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(Brand.accentGradient)
                .frame(width: 6, height: 6)
                .shadow(color: Brand.accentGlow.opacity(0.55), radius: 3)
            Text(text.uppercased())
                .font(Brand.monoSized(10.5, weight: .medium))
                .tracking(1.3)
                .foregroundStyle(Brand.muted)
        }
    }
}

/// The GitHub mark for the sign-in button. Ships as a bundled vector
/// (`Resources/GitHubMark.pdf`) and renders as a template tinted by the
/// button foreground. Falls back to a generic glyph when the asset is missing.
struct GitHubMark: View {
    var size: CGFloat = 16

    private static var cached: NSImage? = {
        guard let url = Bundle.main.url(forResource: "GitHubMark", withExtension: "pdf"),
              let image = NSImage(contentsOf: url) else { return nil }
        image.isTemplate = true
        return image
    }()

    var body: some View {
        if let image = Self.markImage(size: size) {
            image
        } else {
            Image(systemName: "chevron.left.forwardslash.chevron.right")
                .font(.system(size: size, weight: .bold))
        }
    }

    private static func markImage(size: CGFloat) -> Image? {
        guard let mark = cached else { return nil }
        mark.size = NSSize(width: size, height: size)
        return Image(nsImage: mark)
    }
}

/// The import-gate blocker warning in the Add results banner: the block summary
/// plus the acknowledgement checkbox that clears it.
struct GateBlockWarning: View {
    let review: ImportReview
    @Binding var acknowledged: Bool
    let toggleID: String

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Brand.danger)
                Text(review.displaySummary)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Brand.fg)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Toggle(isOn: $acknowledged) {
                Text("I have read the source and want to import it anyway")
                    .font(.system(size: 12))
                    .foregroundStyle(Brand.fg2)
            }
            .toggleStyle(.checkbox)
            .accessibilityIdentifier(toggleID)
            .accessibilityLabel("I have read the source and want to import it anyway")
        }
        .padding(12)
        .background(Brand.danger.opacity(0.08))
        .overlay(shape.strokeBorder(Brand.danger.opacity(0.40), lineWidth: 1))
        .clipShape(shape)
    }
}

/// The local scan's hits, or the clean-scan line when there are none.
struct ScanFindingsList: View {
    let rows: [(slug: String, finding: SkillFinding)]

    var body: some View {
        let total = rows.count
        let slugs = Set(rows.map(\.slug))
        VStack(alignment: .leading, spacing: 6) {
            if total == 0 {
                Text("Local scan: no suspicious patterns. \(ImportGate.scanDisclaimer)")
                    .font(.system(size: 11))
                    .foregroundStyle(Brand.meta)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Local scan: \(total) suspicious line\(total == 1 ? "" : "s") in \(Scan.mainFileName)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Brand.fg)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    let prefix = slugs.count > 1 ? "\(row.slug): " : ""
                    Text("· \(prefix)\(row.finding.description)")
                        .font(Brand.monoSized(11))
                        .foregroundStyle(Brand.fg2)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                Text(ImportGate.scanDisclaimer)
                    .font(.system(size: 11))
                    .foregroundStyle(Brand.meta)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("scanFindings")
    }
}

/// Calm, atmospheric empty/placeholder state.
struct EmptyState: View {
    let icon: String
    let title: String
    let subtitle: String
    var showWash: Bool = false

    var body: some View {
        ZStack {
            if showWash {
                LumenWash(placement: .center, intensity: 0.7)
            }
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Brand.surfaceWarm)
                        .frame(width: 56, height: 56)
                        .overlay(Circle().strokeBorder(Brand.border, lineWidth: 1))
                    Image(systemName: icon)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(Brand.muted)
                }
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Brand.fg)
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 340)
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The index grade shown in the Add source review.
struct GradeBadge: View {
    let level: String

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(tint).frame(width: 5, height: 5)
            Text(ImportGate.label(level))
                .font(Brand.monoSized(11, weight: .medium))
                .foregroundStyle(Brand.fg2)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 3)
        .background(Brand.surface)
        .overlay(Capsule().strokeBorder(tint.opacity(0.45), lineWidth: 1))
        .clipShape(Capsule())
    }

    private var tint: Color {
        switch ImportGate.label(level) {
        case ImportGate.levelGood: return Brand.success
        case ImportGate.levelAverage: return Brand.warn
        case ImportGate.levelPoor: return Brand.danger
        default: return Brand.muted
        }
    }
}
