import SwiftUI
import AppKit
import SkillsRegistryCore

struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var theme: ThemeManager
    @EnvironmentObject var updater: UpdaterManager

    private var appVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "dev"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Eyebrow(text: "Preferences")
                    Text("Settings")
                        .font(.system(size: 24, weight: .semibold))
                        .tracking(-0.3)
                        .foregroundStyle(Brand.fg)
                    Text("Appearance, updates, agent gateway, and your registry.")
                        .font(.system(size: 13.5))
                        .foregroundStyle(Brand.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                appearanceCard
                agentSkillCard
                appCard
                cliCard
                registryCard
            }
            .padding(28)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Brand.bg)
        .task { await state.checkForUpdates() }
    }

    // MARK: - Appearance

    private var appearanceCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Label("Appearance", systemImage: "paintpalette")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Brand.fg)
                    Spacer()
                    Picker("Appearance", selection: $theme.appearance) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 210)
                    .accessibilityIdentifier("appearancePicker")
                }

                Text("Switch between Dark, Light, or System appearance and choose a hue-shifted accent ramp.")
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.muted)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 18) {
                    ForEach(AccentTheme.allCases) { swatch($0) }
                    Spacer()
                }
            }
        }
    }

    private func swatch(_ t: AccentTheme) -> some View {
        let isSelected = theme.accent == t
        return Button {
            withAnimation(.easeOut(duration: 0.2)) { theme.accent = t }
        } label: {
            VStack(spacing: 7) {
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(t.accentGlow.opacity(0.32))
                            .frame(width: 38, height: 38)
                            .blur(radius: 6)
                    }
                    Circle()
                        .fill(t.accentGradient)
                        .frame(width: 28, height: 28)
                        .overlay(
                            Circle().strokeBorder(
                                isSelected ? Brand.fg : Color.white.opacity(0.18),
                                lineWidth: isSelected ? 2 : 1
                            )
                        )
                }
                .frame(width: 36, height: 36)
                Text(t.label)
                    .font(Brand.monoSized(10.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Brand.fg : Brand.meta)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("theme-\(t.rawValue)")
    }

    // MARK: - Agent gateway skill (calm, optional, per-target)

    private var agentSkillCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Agent gateway skill", systemImage: "sparkles")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Brand.fg)
                    Spacer()
                    agentSkillPill
                }

                Text("Optional gateway skill that lets coding agents search and fetch from your registry on demand. ~/.agents/skills covers nearly every agent.")
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.muted)
                    .fixedSize(horizontal: false, vertical: true)

                if !state.metaSkill.targets.isEmpty {
                    let containerShape = RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                    VStack(spacing: 0) {
                        ForEach(Array(state.metaSkill.targets.enumerated()), id: \.element.id) { index, row in
                            agentTargetRow(row, isPrimaryRow: index == 0)
                            if index < state.metaSkill.targets.count - 1 {
                                Divider().overlay(Brand.borderSoft).padding(.horizontal, 14)
                            }
                        }
                    }
                    .background(Brand.surfaceWarm)
                    .overlay(containerShape.strokeBorder(Brand.border, lineWidth: 1))
                    .clipShape(containerShape)
                }
            }
        }
    }

    private func agentTargetRow(_ row: MetaSkill.TargetStatus, isPrimaryRow: Bool) -> some View {
        let actionID = isPrimaryRow ? "installMetaSkill" : "installMetaSkill-\(row.target.dotDir)"
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(row.target.display)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Brand.fg)
                Text("~/\(row.target.dotDir)/skills")
                    .font(Brand.monoSized(11))
                    .foregroundStyle(Brand.meta)
            }
            Spacer()

            switch row.state {
            case .current:
                HStack(spacing: 8) {
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Brand.success)
                        Text("Installed")
                            .font(Brand.monoSized(11, weight: .medium))
                            .foregroundStyle(Brand.fg2)
                    }
                    Button {
                        Task { await state.installMetaSkill(targets: [row.target], force: true) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Brand.muted)
                            .frame(width: 26, height: 26)
                            .background(Brand.surface)
                            .overlay(Circle().strokeBorder(Brand.border, lineWidth: 1))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .disabled(state.metaSkillInstalling)
                    .help("Refresh \(row.target.display) gateway skill")
                    .accessibilityLabel("Refresh \(row.target.display) gateway skill")
                    .accessibilityIdentifier(actionID)
                }

            case .outdated:
                Button {
                    Task { await state.installMetaSkill(targets: [row.target], force: false) }
                } label: {
                    HStack(spacing: 6) {
                        if state.metaSkillInstalling { ProgressView().controlSize(.small) }
                        Text("Refresh")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(compact: true))
                .disabled(state.metaSkillInstalling)
                .accessibilityIdentifier(actionID)

            case .missing:
                Button {
                    Task { await state.installMetaSkill(targets: [row.target], force: false) }
                } label: {
                    HStack(spacing: 6) {
                        if state.metaSkillInstalling { ProgressView().controlSize(.small) }
                        Text("Install")
                    }
                }
                .buttonStyle(GhostButtonStyle(compact: true))
                .disabled(state.metaSkillInstalling)
                .accessibilityIdentifier(actionID)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    @ViewBuilder private var agentSkillPill: some View {
        if state.metaSkill.anyOutdated {
            Pill(text: "update available", dot: Brand.warn)
        } else if state.metaSkill.isInstalledAnywhere {
            Pill(text: "installed", dot: Brand.success)
        } else {
            Pill(text: "not installed", dot: Brand.meta)
        }
    }

    // MARK: - App

    private var appCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("App", systemImage: "app.badge")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Brand.fg)
                    Spacer()
                    Pill(text: "v\(appVersion)", dot: Brand.success)
                }
                Text("Skills Registry updates itself in the background and verifies each release's signature before installing. You can also check now.")
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.muted)
                    .fixedSize(horizontal: false, vertical: true)
                if let failure = updater.lastCheckFailure {
                    Text("Last check failed: \(failure.message)")
                        .font(Brand.monoSized(11))
                        .foregroundStyle(Brand.warn)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("updaterFailureHint")
                }
                HStack(spacing: 10) {
                    Button { updater.checkForUpdates() } label: {
                        Label("Check for updates", systemImage: "arrow.triangle.2.circlepath")
                    }
                    .buttonStyle(PrimaryButtonStyle(compact: true))
                    .disabled(!updater.canCheckForUpdates)
                    .accessibilityIdentifier("checkAppUpdates")
                    Spacer()
                    Toggle("Check automatically", isOn: Binding(
                        get: { updater.automaticallyChecksForUpdates },
                        set: { updater.setAutomaticChecks($0) }))
                        .toggleStyle(.switch)
                        .font(.system(size: 12))
                        .foregroundStyle(Brand.muted)
                        .accessibilityLabel("Check automatically")
                }
                if state.isDemo {
                    Button("Simulate check failure (demo only)") {
                        updater.simulateCheckFailure()
                    }
                    .buttonStyle(GhostButtonStyle(compact: true))
                    .accessibilityIdentifier("simulateUpdateFailure")
                }
            }
        }
    }

    // MARK: - CLI

    private var cliCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Command-line tool", systemImage: "terminal")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Brand.fg)
                    Spacer()
                    if let update = state.cliUpdate {
                        Pill(text: "update → \(update.version.string)", dot: Brand.warn)
                    } else if state.cliInstalled {
                        Pill(text: state.cliVersion ?? "installed", dot: Brand.success)
                    } else {
                        Pill(text: "not installed", dot: Brand.meta)
                    }
                }
                Text("The `skills-registry` CLI handles bulk operations and works offline. One click downloads the latest darwin/arm64 release to ~/.local/bin.")
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.muted)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button {
                        Task { await state.installCLI() }
                    } label: {
                        HStack(spacing: 8) {
                            if state.cliInstalling { ProgressView().controlSize(.small) }
                            Text(state.cliInstalled ? "Reinstall / update" : "Install CLI")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle(compact: true))
                    .disabled(state.cliInstalling)
                    .accessibilityIdentifier("installCLI")

                    Button {
                        Clipboard.copy("curl -fsSL https://raw.githubusercontent.com/\(AppConfig.projectRepo)/main/install.sh | sh")
                        state.showToast("Copied install command", .ok)
                    } label: {
                        Label("Copy install command", systemImage: "doc.on.doc")
                    }
                    .buttonStyle(GhostButtonStyle(compact: true))
                }
                if state.cliInstalled && !state.cliInstallDirOnPath {
                    Text("Note: ~/.local/bin isn't on your PATH. Add it to use `skills-registry` from any shell.")
                        .font(Brand.monoSized(11))
                        .foregroundStyle(Brand.warn)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: - Registry

    private var registryCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                Label("Registry", systemImage: "shippingbox")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Brand.fg)
                if let repo = state.repo {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(repo.fullName)
                                .font(Brand.monoSized(13, weight: .medium))
                                .foregroundStyle(Brand.fg)
                            Text("branch \(state.branch) · \(state.skills.count) skill\(state.skills.count == 1 ? "" : "s")")
                                .font(Brand.monoSized(11))
                                .foregroundStyle(Brand.meta)
                        }
                        Spacer()
                        Button("Switch registry…") { state.switchRegistry() }
                            .buttonStyle(GhostButtonStyle(compact: true))
                            .accessibilityIdentifier("switchRegistry")
                        Button { NSWorkspace.shared.open(repo.htmlURL) } label: {
                            Label("Open", systemImage: "arrow.up.right.square")
                        }
                        .buttonStyle(GhostButtonStyle(compact: true))
                    }
                }
                Divider().overlay(Brand.borderSoft)
                HStack {
                    Text("Signed in as @\(state.identity?.login ?? "")")
                        .font(Brand.monoSized(12))
                        .foregroundStyle(Brand.muted)
                    Spacer()
                    Button("Sign out", role: .destructive) { state.logout() }
                        .buttonStyle(GhostButtonStyle(compact: true))
                }
            }
        }
    }
}
