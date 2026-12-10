import SwiftUI
import SkillsRegistryCore

/// Optional, dismissible notice shown at the top of the main content area
/// solely when the user has the `skills-registry` CLI installed and a newer
/// CLI release is available.
///
/// The macOS app's own self-update is handled by Sparkle's native UI, and the
/// optional agent gateway skill lives calmly in Settings rather than nagging
/// here. When nothing is actionable, this view renders nothing.
struct UpdateBanner: View {
    @EnvironmentObject var state: AppState

    private var showCLI: Bool {
        guard let key = state.cliUpdateKey else { return false }
        return state.cliUpdate != nil && !state.isDismissed(key)
    }

    var body: some View {
        if showCLI, let update = state.cliUpdate, let key = state.cliUpdateKey {
            let have = Semver.firstIn(state.cliVersion ?? "")?.string
            let shape = RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
            HStack(spacing: 12) {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Brand.accentGradient)
                    .frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text("CLI update available")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Brand.fg)
                    Text("skills-registry \(update.version.string) is out" + (have.map { " — you have \($0)" } ?? "") + ".")
                        .font(.system(size: 12))
                        .foregroundStyle(Brand.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 12)
                Button {
                    Task { await state.installCLI() }
                } label: {
                    HStack(spacing: 6) {
                        if state.cliInstalling { ProgressView().controlSize(.small) }
                        Text(state.cliInstalling ? "Updating…" : "Update")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(compact: true))
                .disabled(state.cliInstalling)

                Button {
                    state.dismiss(key)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Brand.muted)
                        .padding(6)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss")
                .help("Dismiss")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(Brand.surface)
            .overlay(shape.strokeBorder(Brand.accent.opacity(0.28), lineWidth: 1))
            .clipShape(shape)
            .shadow(color: Brand.cardShadow, radius: 12, y: 4)
            .padding(.horizontal, 20)
            .padding(.top, 14)
        }
    }
}
