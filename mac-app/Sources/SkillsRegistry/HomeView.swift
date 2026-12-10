import SwiftUI
import AppKit
import SkillsRegistryCore

enum NavSection: String, CaseIterable, Identifiable {
    case browse = "Browse"
    case add = "Add"
    case importLocal = "Import"
    case settings = "Settings"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .browse: return "square.grid.2x2"
        case .add: return "square.and.arrow.down"
        case .importLocal: return "tray.and.arrow.down"
        case .settings: return "gearshape"
        }
    }
}

struct HomeView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider().overlay(Brand.borderSoft)
            content
        }
        .background(Brand.bg)
        .task { await state.checkForUpdates() }
        // VoiceOver announcement: the content swaps with no focus move, so
        // without this a section switch is silent.
        .onChange(of: state.section) { _, new in AccessibilityAnnouncer.post(new.rawValue) }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                Wordmark(size: 15)
                if let repo = state.repo {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(repo.fullName)
                            .font(Brand.monoSized(11.5, weight: .medium))
                            .foregroundStyle(Brand.fg2)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Brand.accentGradient)
                                .frame(width: 6, height: 6)
                                .shadow(color: Brand.accentGlow.opacity(0.6), radius: 3)
                            Text("\(state.branch) · \(state.skills.count) skill\(state.skills.count == 1 ? "" : "s")")
                                .font(Brand.monoSized(10.5))
                                .foregroundStyle(Brand.meta)
                                .lineLimit(1)
                        }
                    }
                    .padding(.top, 2)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 38)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LumenWash(placement: .top, intensity: 0.72).ignoresSafeArea(edges: .top))

            Divider().overlay(Brand.borderSoft)

            VStack(spacing: 4) {
                ForEach(NavSection.allCases) { item in
                    SidebarNavButton(
                        item: item,
                        selected: state.section == item
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) { state.section = item }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 12)

            Spacer()

            Divider().overlay(Brand.borderSoft)
            accountFooter
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
        }
        .frame(width: 220)
        .background(Brand.surface.ignoresSafeArea(edges: .top))
    }

    private var accountFooter: some View {
        HStack(spacing: 10) {
            avatar
            VStack(alignment: .leading, spacing: 1) {
                Text(state.identity?.displayName ?? "—")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Brand.fg)
                    .lineLimit(1)
                Text("@\(state.identity?.login ?? "")")
                    .font(Brand.monoSized(10))
                    .foregroundStyle(Brand.meta)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Menu {
                Button("Open repo on GitHub") {
                    if let repo = state.repo { NSWorkspace.shared.open(repo.htmlURL) }
                }
                Button("Switch registry…") { state.switchRegistry() }
                Divider()
                Button("Sign out", role: .destructive) { state.logout() }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.muted)
                    .frame(width: 24, height: 24)
                    .contentShape(Circle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .frame(width: 24)
            .accessibilityLabel("Account")
        }
    }

    /// The signed-in user's GitHub avatar, falling back to their initial while
    /// loading or if the image can't be fetched.
    private var avatar: some View {
        Group {
            if let url = state.identity?.avatarURL {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        avatarFallback
                    }
                }
            } else {
                avatarFallback
            }
        }
        .frame(width: 28, height: 28)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Brand.border, lineWidth: 1))
    }

    private var avatarFallback: some View {
        Circle()
            .fill(Brand.surfaceRaised)
            .overlay(
                Text(initials)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Brand.accentInk)
            )
    }

    private var initials: String {
        let n = state.identity?.displayName ?? "?"
        return String(n.prefix(1)).uppercased()
    }

    @ViewBuilder private var content: some View {
        VStack(spacing: 0) {
            UpdateBanner()
            Group {
                switch state.section {
                case .browse: BrowseView(section: $state.section)
                case .add: AddView()
                case .importLocal: ImportView()
                case .settings: SettingsView()
                }
            }
            .id(state.section)
            .transition(.opacity)
        }
    }
}

private struct SidebarNavButton: View {
    let item: NavSection
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: item.icon)
                    .font(.system(size: 13, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? Brand.accent : (hovering ? Brand.fg2 : Brand.muted))
                    .frame(width: 18)
                Text(item.rawValue)
                    .font(.system(size: 13, weight: selected ? .semibold : .medium))
                    .foregroundStyle(selected ? Brand.fg : (hovering ? Brand.fg2 : Brand.muted))
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8.5)
            .background(
                Capsule().fill(
                    selected
                        ? Brand.surfaceRaised
                        : hovering
                            ? Brand.surfaceWarm
                            : Color.clear
                )
            )
            .overlay(
                Capsule().strokeBorder(
                    selected ? Brand.accent.opacity(0.28) : Color.clear,
                    lineWidth: 1
                )
            )
            .contentShape(Capsule())
            .onHover { hovering = $0 }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("nav-\(item.rawValue)")
        .animation(.easeOut(duration: 0.14), value: hovering)
        .animation(.easeOut(duration: 0.16), value: selected)
    }
}
