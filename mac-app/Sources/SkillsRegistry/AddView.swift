import SwiftUI
import SkillsRegistryCore

/// "Add" flow: pull skills from an external source (local path, `owner/repo`,
/// a full GitHub/GitLab/git URL, or a GitHub `{tree|blob}/<ref>/<dir>` folder
/// link), multi-select which to take, then publish them to the registry and
/// optionally install them locally. Mirrors `skills-registry add`.
struct AddView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var theme: ThemeManager
    @State private var fetching = false

    @State private var showPicker = false
    @State private var publishing = false
    @State private var progress: (Int, Int) = (0, 0)
    @FocusState private var sourceFocused: Bool

    /// Whether the fetched source is under the import gate.
    private var untrusted: Bool { state.addGate?.untrusted ?? false }

    /// The blocked reviews among the selected skills, if any.
    private var selectedBlocked: [ImportReview] {
        guard let gate = state.addGate else { return [] }
        return state.addPane.selected.compactMap { gate.review(slug: $0) }.filter(\.blocked)
    }

    private var source: Binding<String> {
        Binding(get: { state.addPane.source }, set: { state.addPane.source = $0 })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            head
            Divider().overlay(Brand.borderSoft)
            results
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Brand.bg)
        .sheet(isPresented: $showPicker) {
            AgentPickerSheet(
                title: "Install locally too?",
                subtitle: pickerSubtitle,
                confirmLabel: "Publish + install",
                emptyConfirmLabel: "Publish"
            ) { targets in
                runAdd(targets: targets)
            }
            .environmentObject(theme)
            .preferredColorScheme(theme.appearance.colorScheme)
        }
        .onAppear {
            guard state.isDemo, !state.addPane.didFetch, source.wrappedValue.isEmpty else { return }
            source.wrappedValue = AppState.demoAddSource
            fetch()
        }
        .onChange(of: state.focusSearchRequest) { sourceFocused = true }
    }

    /// The picker subtitle states the registry-only default for untrusted
    /// sources; confirming with zero locations publishes without installing.
    private var pickerSubtitle: String {
        let n = state.addPane.selected.count
        if untrusted {
            return "\(n) skill\(n == 1 ? "" : "s"). \(ImportGate.registryOnlyExplanation)"
        }
        return "\(n) skill\(n == 1 ? "" : "s") will be published to your registry, and optionally installed into the locations you pick."
    }

    private var head: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow(text: "Add from source")
            Text("Add skills")
                .font(.system(size: 24, weight: .semibold))
                .tracking(-0.3)
                .foregroundStyle(Brand.fg)
            Text("Pull skills from a local folder, a GitHub `owner/repo`, a full git URL, or a GitHub `/tree/` or `/blob/` folder link (fetched without cloning the repo).")
                .font(.system(size: 13.5))
                .foregroundStyle(Brand.muted)
                .fixedSize(horizontal: false, vertical: true)

            SearchField(
                icon: "link",
                placeholder: "owner/repo · https://github.com/… · ./local/path",
                text: source,
                focused: $sourceFocused,
                accessibilityID: "addSourceField"
            ) { fetch() }

            HStack(spacing: 10) {
                Button { fetch() } label: {
                    HStack(spacing: 8) {
                        if fetching { ProgressView().controlSize(.small) }
                        Text(fetching ? "Fetching…" : "Fetch")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(compact: true))
                .disabled(state.addPane.source.trimmingCharacters(in: .whitespaces).isEmpty || fetching || publishing)
                .accessibilityIdentifier("addFetch")

                Button { chooseLocalFolder() } label: {
                    Label("Browse…", systemImage: "folder")
                }
                .buttonStyle(GhostButtonStyle(compact: true))
                .disabled(fetching || publishing)

                if !state.addPane.discovered.isEmpty {
                    Button {
                        state.addPane.selected = state.addPane.selected.count == state.addPane.discovered.count
                            ? []
                            : Set(state.addPane.discovered.map(\.slug))
                    } label: {
                        Text(state.addPane.selected.count == state.addPane.discovered.count ? "Deselect all" : "Select all")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Brand.accentInk)
                    .font(.system(size: 12.5, weight: .medium))
                }

                Spacer()

                Button { showPicker = true } label: {
                    HStack(spacing: 8) {
                        if publishing { ProgressView().controlSize(.small) }
                        Text(publishing
                             ? "Adding \(progress.0)/\(progress.1)…"
                             : "Add \(state.addPane.selected.count) selected")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(compact: true))
                .disabled(state.addPane.selected.isEmpty || publishing || fetching
                    || (!selectedBlocked.isEmpty && !state.addPane.acknowledgedBlock))
                .accessibilityIdentifier("addSelected")
            }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 22)
    }

    @ViewBuilder private var results: some View {
        if fetching && state.addPane.discovered.isEmpty {
            VStack {
                Spacer()
                LumenThinkingOrb(size: 42, label: "Resolving and scanning source…")
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let fetchError = state.addPane.fetchError {
            EmptyState(
                icon: "exclamationmark.triangle",
                title: "Fetch failed",
                subtitle: "Couldn't resolve or scan that source — check the path or URL and try again. \(fetchError)"
            )
        } else if state.addPane.discovered.isEmpty {
            EmptyState(
                icon: state.addPane.didFetch ? "tray" : "square.and.arrow.down",
                title: state.addPane.didFetch ? "Nothing new to add" : "Fetch a source to begin",
                subtitle: state.addPane.didFetch
                    ? "No SKILL.md files found, or every discovered skill is already in your registry."
                    : "Enter a source above and press Fetch — we'll list the skills it contains.",
                showWash: !state.addPane.didFetch
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    if let gate = state.addGate, gate.untrusted {
                        gateBanner(gate)
                    }
                    ForEach(state.addPane.discovered) { sk in
                        row(sk)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 18)
            }
        }
    }

    /// Distinct hits across the gate's reviews.
    private func scanRows(_ gate: AddGate) -> [(slug: String, finding: SkillFinding)] {
        var seen = Set<String>()
        var out: [(slug: String, finding: SkillFinding)] = []
        for review in gate.reviews {
            for finding in review.findings {
                let key = "\(finding.rule)\u{0}\(finding.line)\u{0}\(finding.excerpt)"
                guard seen.insert(key).inserted else { continue }
                out.append((review.slug, finding))
            }
        }
        return out
    }

    /// The import-gate banner for an untrusted source: origin, index grades,
    /// local scan, registry-only default, and acknowledgement when blocked.
    private func gateBanner(_ gate: AddGate) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.shield.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.warn)
                Text("Untrusted source — \(gate.assessment.reason)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Brand.fg)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("Public skill index grades:")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Brand.fg2)
            VStack(alignment: .leading, spacing: 6) {
                ForEach(gate.scores.lines, id: \.name) { line in
                    HStack(spacing: 8) {
                        Text(line.name)
                            .font(Brand.monoSized(11))
                            .foregroundStyle(Brand.muted)
                            .frame(width: 96, alignment: .leading)
                        GradeBadge(level: line.level)
                        Spacer()
                    }
                }
            }
            if !gate.indexed {
                Text("(the index has no row for this folder; unscored means unvetted, not safe)")
                    .font(.system(size: 11))
                    .foregroundStyle(Brand.meta)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(ImportGate.gradeDisclaimer)
                    .font(.system(size: 11))
                    .foregroundStyle(Brand.meta)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("Default: publish to your registry only. No agent folder is written unless you opt in, and nothing under scripts/ is ever run.")
                .font(.system(size: 11))
                .foregroundStyle(Brand.meta)
                .fixedSize(horizontal: false, vertical: true)
            ScanFindingsList(rows: scanRows(gate))
                .accessibilityIdentifier("addScanFindings")
            if let first = selectedBlocked.first {
                GateBlockWarning(
                    review: first,
                    acknowledged: Binding(
                        get: { state.addPane.acknowledgedBlock },
                        set: { state.addPane.acknowledgedBlock = $0 }
                    ),
                    toggleID: "addAllowUnsafe"
                )
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Brand.surface)
        .overlay(shape.strokeBorder(Brand.warn.opacity(0.32), lineWidth: 1))
        .clipShape(shape)
        .shadow(color: Brand.cardShadow, radius: 12, y: 4)
        .accessibilityIdentifier("addGateBanner")
    }

    private func row(_ sk: LocalSkill) -> some View {
        let isSelected = state.addPane.selected.contains(sk.slug)
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button {
            if isSelected {
                state.addPane.selected.remove(sk.slug)
            } else {
                state.addPane.selected.insert(sk.slug)
            }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(isSelected ? Brand.accent : Brand.surfaceWarm)
                        .frame(width: 20, height: 20)
                        .overlay(
                            Circle().strokeBorder(
                                isSelected ? Brand.accent : Brand.border,
                                lineWidth: 1.5
                            )
                        )
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Brand.onAccent)
                    }
                }
                .padding(.top, 2)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(sk.name)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Brand.fg)
                        Text(sk.slug)
                            .font(Brand.monoSized(10.5))
                            .foregroundStyle(Brand.accentInk)
                    }
                    Text(sk.description)
                        .font(.system(size: 12.5))
                        .foregroundStyle(Brand.muted)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(isSelected ? Brand.surfaceRaised : Brand.surface)
            .overlay(
                shape.strokeBorder(
                    isSelected ? Brand.accent.opacity(0.36) : Brand.border,
                    lineWidth: 1
                )
            )
            .clipShape(shape)
            .contentShape(shape)
        }
        .buttonStyle(RowButtonStyle())
        .animation(.easeOut(duration: 0.14), value: isSelected)
    }

    private func fetch(trusted: Bool = false) {
        guard !fetching && !publishing else { return }
        let src = state.addPane.source.trimmingCharacters(in: .whitespaces)
        guard !src.isEmpty else { return }
        fetching = true
        state.addPane.fetchError = nil
        state.addPane.acknowledgedBlock = false
        Task {
            do {
                let found = try await state.resolveAndScan(src, trustedLocalDir: trusted)
                state.addPane = state.addPane.fetched(found)
            } catch {
                state.addPane = state.addPane.fetched(nil, error: error.localizedDescription)
            }
            state.addPane.didFetch = true
            fetching = false
        }
    }

    private func chooseLocalFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Use folder"
        panel.message = "Choose a folder containing skills"
        if panel.runModal() == .OK, let url = panel.url {
            state.addPane.source = url.path
            fetch(trusted: true)
        }
    }

    private func runAdd(targets: [AgentTarget]) {
        let chosen = state.addPane.discovered.filter { state.addPane.selected.contains($0.slug) }
        guard !chosen.isEmpty else { return }
        guard selectedBlocked.isEmpty || state.addPane.acknowledgedBlock else { return }
        publishing = true
        progress = (0, chosen.count)
        Task {
            await state.publishAndInstall(
                chosen,
                targets: targets,
                allowUnsafe: state.addPane.acknowledgedBlock
            ) { done, total in
                Task { @MainActor in self.progress = (done, total) }
            }
            publishing = false
            state.addPane.acknowledgedBlock = false
            state.addPane = state.addPane.published(keepList: state.isDemo)
            state.addPane.didFetch = true
        }
    }
}
