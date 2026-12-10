import SwiftUI
import AppKit
import SkillsRegistryCore

struct SetupView: View {
    @EnvironmentObject var state: AppState
    @State private var newName = "skills-registry"
    @State private var isPrivate = true
    @State private var connectManual = ""
    @FocusState private var focusedField: SetupField?

    /// Tab order for the Setup inputs (onboarding-9): name, then connect.
    private enum SetupField: Hashable { case name, connect }

    var body: some View {
        ZStack(alignment: .top) {
            LumenWash(placement: .top, intensity: 0.75)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header

                    if let err = state.setupError {
                        let shape = RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(Brand.danger)
                                .padding(.top, 2)
                            Text(err)
                                .font(.system(size: 13))
                                .foregroundStyle(Brand.fg2)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 8)
                            Button {
                                state.setupError = nil
                            } label: {
                                Image(systemName: "xmark").font(.system(size: 11, weight: .semibold))
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(Brand.muted)
                            .accessibilityIdentifier("dismissSetupError")
                        }
                        .padding(14)
                        .background(Brand.danger.opacity(0.08))
                        .overlay(shape.strokeBorder(Brand.danger.opacity(0.38), lineWidth: 1))
                        .clipShape(shape)
                        .accessibilityIdentifier("setupErrorCard")
                    }

                    if state.isListingRepos && state.installRepos.isEmpty {
                        HStack(spacing: 12) {
                            ProgressView().controlSize(.small).tint(Brand.accent)
                            Text("Checking your GitHub App installation…")
                                .font(Brand.monoSized(12))
                                .foregroundStyle(Brand.muted)
                        }
                        .padding(.vertical, 12)
                    }

                    createCard
                    connectCard
                    installAppCard
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
                .padding(.top, 46)
                .frame(maxWidth: 720, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Wordmark(size: 19)
            Eyebrow(text: "Set up your registry")
            Text("Pick where your skills live")
                .font(.system(size: 28, weight: .semibold))
                .tracking(-0.4)
                .foregroundStyle(Brand.fg)
            Text("Create a fresh registry repository, or connect one the Skills Registry app and CLI can access.")
                .font(.system(size: 14))
                .foregroundStyle(Brand.muted)
                .fixedSize(horizontal: false, vertical: true)
            if let id = state.identity {
                Pill(text: "Signed in as \(id.login)", dot: Brand.success)
            }
        }
    }

    private var createCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                Label("Create a new registry", systemImage: "plus.circle.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Brand.fg)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 12) {
                        TextField("repo name", text: $newName)
                            .textFieldStyle(.plain)
                            .font(Brand.monoSized(13))
                            .foregroundStyle(Brand.fg)
                            .focused($focusedField, equals: .name)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9.5)
                            .stadiumInputContainer(focused: focusedField == .name)
                            .accessibilityIdentifier("newRepoName")
                        SegmentedPill(
                            selection: $isPrivate,
                            options: [
                                .init(value: true, label: "Private", id: "visibility-private"),
                                .init(value: false, label: "Public", id: "visibility-public"),
                            ]
                        )
                        .frame(width: 164)
                    }
                    if let hint = SetupValidation.repoNameHint(newName) {
                        Text(hint)
                            .font(Brand.monoSized(11))
                            .foregroundStyle(Brand.warn)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("newRepoNameHint")
                    }
                }
                Button {
                    Task { await state.createRegistry(name: newName.trimmingCharacters(in: .whitespaces), isPrivate: isPrivate) }
                } label: {
                    HStack(spacing: 8) {
                        if state.isCreatingRepo { ProgressView().controlSize(.small) }
                        Text("Create \(state.identity?.login ?? "you")/\(newName)")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .keyboardShortcut(.defaultAction)
                .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty
                    || SetupValidation.repoNameHint(newName) != nil || state.isCreatingRepo)
                .accessibilityIdentifier("createRegistry")

                Text("Needs the app's Administration permission. If it's not granted, we'll open github.com to create it, then you can connect it below.")
                    .font(Brand.monoSized(11))
                    .foregroundStyle(Brand.meta)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var connectCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Connect an existing repo", systemImage: "link")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Brand.fg)
                    Spacer()
                    Button { Task { await state.loadInstallations() } } label: {
                        Image(systemName: "arrow.clockwise").font(.system(size: 12))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Brand.muted)
                    .accessibilityLabel("Refresh repositories")
                }

                if state.installRepos.isEmpty {
                    Text("No repositories accessible yet. Install the app below, then refresh.")
                        .font(.system(size: 13))
                        .foregroundStyle(Brand.muted)
                } else {
                    let listShape = RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                    VStack(spacing: 0) {
                        ForEach(state.installRepos, id: \.fullName) { r in
                            Button {
                                if let ref = RepoRef(fullName: r.fullName) {
                                    Task { await state.connect(ref, branch: r.defaultBranch) }
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: r.isPrivate ? "lock.fill" : "book.closed")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Brand.muted)
                                    Text(r.fullName)
                                        .font(Brand.monoSized(13))
                                        .foregroundStyle(Brand.fg)
                                    Spacer()
                                    Text(r.defaultBranch)
                                        .font(Brand.monoSized(11))
                                        .foregroundStyle(Brand.meta)
                                    Image(systemName: "arrow.right")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Brand.accent)
                                }
                                .padding(.vertical, 11)
                                .padding(.horizontal, 14)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(RowButtonStyle())
                            if r.fullName != state.installRepos.last?.fullName {
                                Divider().overlay(Brand.borderSoft).padding(.horizontal, 14)
                            }
                        }
                    }
                    .background(Brand.surfaceWarm)
                    .overlay(listShape.strokeBorder(Brand.border, lineWidth: 1))
                    .clipShape(listShape)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        TextField("owner/repo", text: $connectManual)
                            .textFieldStyle(.plain)
                            .font(Brand.monoSized(13))
                            .foregroundStyle(Brand.fg)
                            .focused($focusedField, equals: .connect)
                            .onSubmit { connectManualSubmit() }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .stadiumInputContainer(focused: focusedField == .connect)
                            .accessibilityIdentifier("connectManual")
                        Button("Connect") { connectManualSubmit() }
                            .buttonStyle(GhostButtonStyle())
                            .disabled(connectManual.trimmingCharacters(in: .whitespaces).isEmpty
                                || SetupValidation.repoRefHint(connectManual) != nil)
                            .accessibilityIdentifier("connectManualButton")
                    }
                    if let hint = SetupValidation.repoRefHint(connectManual) {
                        Text(hint)
                            .font(Brand.monoSized(11))
                            .foregroundStyle(Brand.warn)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("connectManualHint")
                    }
                }
            }
        }
    }

    private func connectManualSubmit() {
        if let ref = RepoRef(fullName: connectManual.trimmingCharacters(in: .whitespaces)) {
            Task { await state.connect(ref, branch: "main") }
        } else {
            state.showToast("Enter owner/repo", .error)
        }
    }

    private var installAppCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Label("Don't see your repo?", systemImage: "puzzlepiece.extension")
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(Brand.fg)
                Text("Install the Skills Registry GitHub App on the repository you want, then refresh. This grants the app access to manage that registry.")
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.muted)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 12) {
                    Button {
                        NSWorkspace.shared.open(AppConfig.appInstallURL)
                    } label: {
                        Label("Install GitHub App", systemImage: "arrow.up.right.square")
                    }
                    .buttonStyle(GhostButtonStyle(compact: true))
                    Button { Task { await state.loadInstallations() } } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Brand.muted)
                    .font(.system(size: 12.5, weight: .medium))
                }
            }
        }
    }
}
