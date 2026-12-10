import SwiftUI
import AppKit
import SkillsRegistryCore

struct BrowseView: View {
    @EnvironmentObject var state: AppState

    @Binding var section: NavSection

    /// Search text + selection live in `AppState` so switching sections or
    /// re-theming the accent keeps the list filtered and the detail open.
    private var query: Binding<String> {
        Binding(get: { state.browsePane.query }, set: { state.browsePane.query = $0 })
    }
    private var selected: Binding<String?> {
        Binding(get: { state.browsePane.selectedSlug }, set: { state.browsePane.selectedSlug = $0 })
    }
    @FocusState private var searchFocused: Bool

    private var filtered: [SkillSummary] {
        let q = state.browsePane.query.trimmingCharacters(in: .whitespaces)
        if q.isEmpty { return state.skills.sorted { $0.slug < $1.slug } }
        // Browse shows every match (like the CLI list TUI), so rank without
        // the headless-search top-N cap; the header count stays truthful.
        return scoreAndSort(state.skills, query: q, limit: state.skills.count)
    }

    private var isEmptyRegistry: Bool {
        state.skills.isEmpty && !state.skillsLoading && state.skillsError == nil
    }

    var body: some View {
        Group {
            if isEmptyRegistry {
                WelcomeCard(section: $section) { publish() }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Brand.bg)
            } else {
                HStack(spacing: 0) {
                    listColumn
                    Divider().overlay(Brand.borderSoft)
                    detailColumn
                }
            }
        }
        .onChange(of: state.skills) { _, skills in
            // Reset the detail pane if the selected skill is gone (e.g. removed).
            if let s = state.browsePane.selectedSlug, !skills.contains(where: { $0.slug == s }) {
                state.browsePane.selectedSlug = nil
            }
        }
        .task {
            // Demo-only screenshot hook: preselect a skill so the detail pane
            // (including its compact layout) can be captured without clicks.
            if state.browsePane.selectedSlug == nil, let slug = DemoHooks.preselectedSkill,
               state.skills.contains(where: { $0.slug == slug }) {
                state.browsePane.selectedSlug = slug
            }
        }
        // Cmd-F focuses search, Cmd-R refreshes the list (design-a11y-4).
        .onChange(of: state.focusSearchRequest) { searchFocused = true }
        .onChange(of: state.refreshRequest) { Task { await state.refreshSkills() } }
    }

    private var listColumn: some View {
        VStack(spacing: 0) {
            // Search + actions
            VStack(spacing: 10) {
                SearchField(
                    icon: "magnifyingglass",
                    placeholder: "Search skills…",
                    text: query,
                    focused: $searchFocused,
                    accessibilityID: "searchField"
                )

                HStack(spacing: 8) {
                    Text(state.skillsLoading && !state.skills.isEmpty
                         ? "Refreshing…"
                         : "\(filtered.count) skill\(filtered.count == 1 ? "" : "s")")
                        .font(Brand.monoSized(11))
                        .foregroundStyle(Brand.meta)
                    Spacer()
                    Button { Task { await state.refreshSkills() } } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11.5, weight: .medium))
                            .rotationEffect(.degrees(state.skillsLoading ? 360 : 0))
                            .animation(
                                state.skillsLoading
                                    ? .linear(duration: 0.8).repeatForever(autoreverses: false)
                                    : .default,
                                value: state.skillsLoading
                            )
                            .opacity(state.skillsLoading ? 0.45 : 1)
                            .frame(width: 24, height: 24)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Brand.muted)
                    .disabled(state.skillsLoading)
                    .accessibilityIdentifier("refreshButton")
                    .accessibilityLabel("Refresh skills")
                    .help("Refresh skill list")

                    Button { publish() } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.system(size: 10, weight: .bold))
                            Text("Publish")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(Brand.accentInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background(Brand.accent.opacity(0.12))
                        .overlay(Capsule().strokeBorder(Brand.accent.opacity(0.24), lineWidth: 1))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("publishButton")
                }

                // A failed refresh keeps the stale list on screen and surfaces
                // the failure here, with the full error on hover.
                if state.skillsError != nil, !state.skills.isEmpty {
                    let shape = RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(Brand.danger)
                        Text("Refresh failed")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Brand.fg2)
                        Spacer()
                        Button("Retry") { Task { await state.refreshSkills() } }
                            .buttonStyle(.plain)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Brand.accentInk)
                            .accessibilityIdentifier("refreshRetryButton")
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Brand.danger.opacity(0.10))
                    .overlay(shape.strokeBorder(Brand.danger.opacity(0.38), lineWidth: 1))
                    .clipShape(shape)
                    .help(state.skillsError ?? "")
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 12)

            Divider().overlay(Brand.borderSoft)

            if state.skillsTruncated {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Brand.warn)
                    Text("Results incomplete — the registry is too large for GitHub's file listing, so some skills may be missing.")
                        .font(.system(size: 11))
                        .foregroundStyle(Brand.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Brand.warn.opacity(0.08))
                Divider().overlay(Brand.borderSoft)
            }

            if state.skillsLoading && state.skills.isEmpty {
                VStack {
                    Spacer()
                    LumenThinkingOrb(size: 38, label: "Loading skills…")
                    Spacer()
                }
            } else if state.skills.isEmpty, let err = state.skillsError {
                VStack(spacing: 0) {
                    EmptyState(icon: "exclamationmark.triangle", title: "Couldn't load skills", subtitle: err)
                    Button("Retry") { Task { await state.refreshSkills() } }
                        .buttonStyle(GhostButtonStyle())
                        .padding(.bottom, 24)
                        .accessibilityIdentifier("refreshRetryButtonEmpty")
                }
            } else if state.skills.isEmpty {
                WelcomeCard(section: $section) { publish() }
            } else if filtered.isEmpty {
                EmptyState(
                    icon: "magnifyingglass",
                    title: state.browsePane.query.isEmpty ? "No skills yet" : "No matches",
                    subtitle: state.browsePane.query.isEmpty
                        ? "Publish one, or import your local skills."
                        : "Try a different search term."
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(filtered) { skill in
                            ListRowButton(
                                selected: state.browsePane.selectedSlug == skill.slug,
                                hint: "Selects this skill",
                                identifier: "skillRow-\(skill.slug)",
                                previewHover: state.demoHoverPreview && skill.slug == filtered.first?.slug,
                                action: {
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        state.browsePane.selectedSlug = skill.slug
                                    }
                                }
                            ) {
                                SkillRow(skill: skill)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                .animation(.easeInOut(duration: 0.18), value: state.browsePane.query)
            }
        }
        .frame(width: 300)
        .background(Brand.bg)
    }

    @ViewBuilder private var detailColumn: some View {
        ZStack {
            if let slug = state.browsePane.selectedSlug {
                SkillDetailView(slug: slug).id(slug)
                    .transition(.opacity)
            } else {
                EmptyState(
                    icon: "doc.richtext",
                    title: "Select a skill",
                    subtitle: "Pick a skill on the left to read its SKILL.md with full markdown rendering.",
                    showWash: true
                )
                .transition(.opacity)
            }
        }
    }

    private func publish() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Publish"
        panel.message = "Choose a folder containing a SKILL.md"
        if panel.runModal() == .OK, let url = panel.url {
            Task { await state.publishFolder(url) }
        }
    }
}

/// First-run card shown when the registry has no skills yet: names the
/// registry so the user knows where they are, and offers ways to fill it.
struct WelcomeCard: View {
    @EnvironmentObject var state: AppState
    @Binding var section: NavSection
    let onPublish: () -> Void

    var body: some View {
        ZStack {
            LumenWash(placement: .center, intensity: 0.85)
                .ignoresSafeArea()
            VStack {
                Spacer()
                Card(padding: 28, cornerRadius: Radius.lg) {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(Brand.accentGlow.opacity(0.24))
                                    .frame(width: 64, height: 64)
                                    .blur(radius: 14)
                                AppLogoView(size: 48)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Welcome to your registry")
                                    .font(.system(size: 19, weight: .semibold))
                                    .tracking(-0.2)
                                    .foregroundStyle(Brand.fg)
                                if let repo = state.repo {
                                    Link(destination: repo.htmlURL) {
                                        Text(repo.fullName)
                                            .font(Brand.monoSized(12))
                                            .foregroundStyle(Brand.accentInk)
                                    }
                                    .accessibilityIdentifier("welcomeRepoLink")
                                }
                            }
                        }

                        Text("Your registry is empty. Pick a starting point — each takes under a minute.")
                            .font(.system(size: 13.5))
                            .foregroundStyle(Brand.muted)
                            .fixedSize(horizontal: false, vertical: true)

                        VStack(spacing: 10) {
                            welcomeButton(
                                title: "Import local skills",
                                subtitle: "Bulk-import from ~/.agents/skills and ~/.claude/skills",
                                systemImage: "tray.and.arrow.down",
                                id: "welcomeImport"
                            ) { section = .importLocal }
                            welcomeButton(
                                title: "Publish a folder",
                                subtitle: "Upload any local folder containing a SKILL.md",
                                systemImage: "plus",
                                id: "welcomePublish"
                            ) { onPublish() }
                        }
                    }
                }
                .frame(maxWidth: 440)
                .padding(.horizontal, 28)
                .accessibilityIdentifier("welcomeCard")
                Spacer()
            }
        }
    }

    private func welcomeButton(
        title: String,
        subtitle: String,
        systemImage: String,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
        return Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Brand.accent.opacity(0.14))
                        .frame(width: 32, height: 32)
                    Image(systemName: systemImage)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Brand.accent)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(Brand.fg)
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Brand.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Brand.meta)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Brand.surfaceWarm)
            .overlay(shape.strokeBorder(Brand.border, lineWidth: 1))
            .clipShape(shape)
            .contentShape(shape)
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityIdentifier(id)
    }
}

struct SkillRow: View {
    let skill: SkillSummary
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(skill.name)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(Brand.fg)
                .lineLimit(1)
            if skill.name.caseInsensitiveCompare(skill.slug) != .orderedSame {
                Text(skill.slug)
                    .font(Brand.monoSized(10.5))
                    .foregroundStyle(Brand.accentInk)
                    .lineLimit(1)
            }
            if !skill.description.isEmpty {
                Text(skill.description)
                    .font(.system(size: 12))
                    .foregroundStyle(Brand.muted)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
