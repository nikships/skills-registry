import SwiftUI
import AppKit
import MarkdownUI
import SkillsRegistryCore

struct SkillDetailView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var theme: ThemeManager
    let slug: String

    @State private var detail: SkillDetail?
    @State private var loading = true
    @State private var error: String?
    @State private var confirmRemove = false
    @State private var showInstall = false
    @State private var isEditing = false
    @State private var draft = ""
    @State private var saving = false
    @State private var confirmDiscard = false
    @FocusState private var editorFocused: Bool

    // Multi-file browsing. SKILL.md renders from `detail.markdown`; other files
    // are fetched lazily into `auxText`.
    @State private var selectedFile = "SKILL.md"
    @State private var auxText: String?
    @State private var auxLoading = false
    @State private var auxError: String?

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.width < DetailLayout.compactWidth
            VStack(spacing: 0) {
                header(compact: compact)
                Divider().overlay(Brand.borderSoft)
                content(compact: compact)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Brand.bg)
        .task(id: slug) { await load() }
        .confirmationDialog(
            "Remove \(slug) from the registry?",
            isPresented: $confirmRemove,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) { Task { await state.remove(slug) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes the \(slug)/ folder from \(state.repo?.fullName ?? "the repo"), clears its local download, and removes it from your agent folders. It can't be undone from here.")
        }
        .confirmationDialog(
            "Discard unsaved changes to \(slug)?",
            isPresented: $confirmDiscard,
            titleVisibility: .visible
        ) {
            Button("Discard Changes", role: .destructive) { discardEditing() }
                .accessibilityIdentifier("discardSkillEdit")
            Button("Keep Editing", role: .cancel) { refocusEditor() }
                .accessibilityIdentifier("keepEditingSkill")
        } message: {
            Text("Your edits to SKILL.md haven't been saved.")
        }
        // Esc cancels the edit (and asks first when dirty). Nil while the
        // discard sheet is up so that sheet keeps Escape for Keep Editing.
        .onExitCommand(perform: (isEditing && !confirmDiscard) ? { cancelEditing() } : nil)
        .sheet(isPresented: $showInstall) {
            AgentPickerSheet(
                title: "Install \(detail?.name ?? slug)",
                subtitle: "Copy this skill's files into your selected location at <dir>/skills/\(slug)/.",
                confirmLabel: "Install"
            ) { targets in
                Task { await state.installRegistrySkill(slug, targets: targets) }
            }
            .environmentObject(theme)
            .preferredColorScheme(theme.appearance.colorScheme)
        }
    }

    private func header(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 7) {
                    Text(detail?.name ?? slug)
                        .font(.system(size: compact ? 20 : 24, weight: .semibold))
                        .tracking(-0.3)
                        .foregroundStyle(Brand.fg)
                    // A skill with no frontmatter falls back to name == slug,
                    // so the pill would repeat the title verbatim — hide it.
                    if detail?.name != slug {
                        Pill(text: slug, dot: Brand.accent)
                    }
                }
                Spacer(minLength: 12)
                actions(compact: compact)
            }
            if let d = detail, Frontmatter.hasUnclosedFence(d.markdown) {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle")
                    Text("Frontmatter block never closes, showing raw file")
                }
                .font(Brand.monoSized(11))
                .foregroundStyle(Brand.meta)
                .accessibilityIdentifier("unclosedFrontmatterHint")
            }
            if let d = detail, !d.description.isEmpty {
                Text(d.description)
                    .font(.system(size: 13.5))
                    .foregroundStyle(Brand.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: DetailLayout.readingWidth, alignment: .leading)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
    }

    private func actions(compact: Bool) -> some View {
        HStack(spacing: 8) {
            if isEditing {
                Button("Cancel") { cancelEditing() }
                    .buttonStyle(GhostButtonStyle(compact: true))
                    .disabled(saving || confirmDiscard)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("cancelSkillEdit")
                Button { Task { await saveEditing() } } label: {
                    HStack(spacing: 6) {
                        if saving { ProgressView().controlSize(.small) }
                        Text(saving ? "Saving…" : "Save")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(compact: true))
                .disabled(saving || draft == detail?.markdown)
                .keyboardShortcut("s", modifiers: .command)
                .accessibilityIdentifier("saveSkillEdit")
            } else {
                // Prominent luminous primary Install CTA (also enabled in demo
                // mode so the streamlined AgentPickerSheet can be exercised).
                Button { showInstall = true } label: {
                    if compact {
                        Image(systemName: "arrow.down.circle.fill").font(.system(size: 13))
                    } else {
                        Label("Install", systemImage: "arrow.down.circle.fill")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(compact: true))
                .disabled(detail == nil)
                .help("Install this skill locally")
                .accessibilityIdentifier("installSkill")

                Button { beginEditing() } label: {
                    if compact {
                        Image(systemName: "pencil").font(.system(size: 12))
                    } else {
                        Label("Edit", systemImage: "pencil")
                    }
                }
                .buttonStyle(GhostButtonStyle(compact: true))
                .disabled(detail == nil)
                .help("Edit SKILL.md")
                .accessibilityIdentifier("editSkill")

                // Quiet grouped secondary icon pills
                HStack(spacing: 2) {
                    Button {
                        if let target = copyTarget {
                            Clipboard.copy(target.text)
                            state.showToast("Copied \(target.name)", .ok)
                        }
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 12))
                            .frame(width: 28, height: 26)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(copyTarget == nil ? Brand.meta.opacity(0.45) : Brand.fg2)
                    .disabled(copyTarget == nil)
                    .accessibilityIdentifier("copySkillFile")
                    .accessibilityLabel(copyTarget.map { "Copy \($0.name)" } ?? "Copy")
                    .hoverHelp(copyHelp, disabled: copyTarget == nil)

                    Button { openOnGitHub() } label: {
                        Image(systemName: "arrow.up.right.square")
                            .font(.system(size: 12))
                            .frame(width: 28, height: 26)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(state.isDemo ? Brand.meta.opacity(0.45) : Brand.fg2)
                    .disabled(state.isDemo)
                    .accessibilityIdentifier("openOnGitHub")
                    .accessibilityLabel("Open on GitHub")
                    .accessibilityHint(state.isDemo ? "Unavailable in demo mode" : "Opens this skill on GitHub")
                    .hoverHelp(state.isDemo ? "Unavailable in demo mode" : "Open \(slug) on GitHub",
                               disabled: state.isDemo)

                    if !state.isDemo {
                        Button { confirmRemove = true } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 12))
                                .frame(width: 28, height: 26)
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Brand.muted)
                        .help("Remove this skill from the registry")
                        .accessibilityLabel("Remove skill")
                        .accessibilityIdentifier("removeSkill")
                    }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .background(Brand.surfaceWarm)
                .overlay(Capsule().strokeBorder(Brand.border, lineWidth: 1))
                .clipShape(Capsule())
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    @ViewBuilder private func content(compact: Bool) -> some View {
        if loading {
            VStack {
                Spacer()
                LumenThinkingOrb(size: 40, label: "Loading skill…")
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else if let error {
            EmptyState(icon: "exclamationmark.triangle", title: "Couldn't load", subtitle: error)
        } else if let d = detail {
            if compact && d.files.count > 1 {
                VStack(spacing: 0) {
                    fileMenu(d.files)
                    Divider().overlay(Brand.borderSoft)
                    fileViewer(d)
                }
            } else {
                HStack(spacing: 0) {
                    fileViewer(d)
                    if d.files.count > 1 {
                        Divider().overlay(Brand.borderSoft)
                        fileRail(d.files)
                    }
                }
            }
        }
    }

    @ViewBuilder private func fileViewer(_ d: SkillDetail) -> some View {
        if selectedFile == "SKILL.md" {
            if isEditing {
                TextEditor(text: $draft)
                    .font(Brand.monoSized(13))
                    .foregroundStyle(Brand.fg)
                    .scrollContentBackground(.hidden)
                    .padding(20)
                    .background(Brand.bg)
                    .accessibilityLabel("SKILL.md editor")
                    .accessibilityIdentifier("skillEditor")
                    .focused($editorFocused)
                    .onAppear { refocusEditor() }
                    .onChange(of: draft) { _, new in persistDraft(new) }
                    .onDisappear { persistDraft(draft) }
            } else {
                ScrollView {
                    // Render the body only — the frontmatter's name/description
                    // already appear in the header, and a leading H1 repeating
                    // the name is suppressed. "Copy" still copies the raw file.
                    Markdown(Frontmatter.displayBody(d.markdown, name: d.name))
                        .markdownTheme(.brand)
                        .textSelection(.enabled)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 24)
                        .frame(maxWidth: DetailLayout.readingWidth, alignment: .leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        } else if auxLoading {
            VStack {
                Spacer()
                LumenThinkingOrb(size: 36, label: "Loading file…")
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else if let auxError {
            EmptyState(icon: "exclamationmark.triangle", title: "Couldn't load file", subtitle: auxError)
        } else if let auxText {
            ScrollView {
                if selectedFile.hasSuffix(".md") {
                    Markdown(auxText)
                        .markdownTheme(.brand)
                        .textSelection(.enabled)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 24)
                        .frame(maxWidth: DetailLayout.readingWidth, alignment: .leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text(auxText)
                        .font(Brand.monoSized(12.5))
                        .foregroundStyle(Brand.fg2)
                        .textSelection(.enabled)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 24)
                        .frame(maxWidth: DetailLayout.readingWidth, alignment: .leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func fileRail(_ files: [String]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("FILES")
                .font(Brand.monoSized(10, weight: .medium))
                .tracking(1.3)
                .foregroundStyle(Brand.meta)
                .padding(.horizontal, 14)
                .padding(.top, 18)
                .padding(.bottom, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(files, id: \.self) { f in
                        fileRow(f)
                    }
                }
                .padding(.horizontal, 6)
            }
        }
        .frame(width: DetailLayout.fileRailWidth)
        .background(Brand.surface)
    }

    /// Compact replacement for the file rail: a single menu row pinned under
    /// the header. Used below `DetailLayout.compactWidth`.
    private func fileMenu(_ files: [String]) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
        return Menu {
            ForEach(files, id: \.self) { f in
                Button(f) { selectFile(f) }
                    .disabled(isEditing && f != selectedFile)
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon(for: selectedFile))
                    .font(.system(size: 11))
                    .foregroundStyle(Brand.accent)
                    .frame(width: 14)
                Text(selectedFile)
                    .font(Brand.monoSized(11.5))
                    .foregroundStyle(Brand.fg)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10))
                    .foregroundStyle(Brand.muted)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Brand.surfaceWarm)
            .overlay(shape.strokeBorder(Brand.border, lineWidth: 1))
            .clipShape(shape)
            .contentShape(shape)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .disabled(isEditing)
        .help("Choose a file in this skill")
        .accessibilityIdentifier("fileMenu")
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
    }

    private func fileRow(_ f: String) -> some View {
        let active = f == selectedFile
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return Button { selectFile(f) } label: {
            HStack(spacing: 6) {
                Image(systemName: icon(for: f))
                    .font(.system(size: 11))
                    .foregroundStyle(active ? Brand.accent : Brand.muted)
                    .frame(width: 13)
                Text(f)
                    .font(Brand.monoSized(10.5))
                    .foregroundStyle(active ? Brand.fg : Brand.fg2)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6.5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(active ? Brand.surfaceRaised : Color.clear)
            .overlay(shape.strokeBorder(active ? Brand.accent.opacity(0.24) : Color.clear, lineWidth: 1))
            .clipShape(shape)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .disabled(isEditing && !active)
        .accessibilityIdentifier("file-\(f)")
    }

    private func selectFile(_ f: String) {
        guard f != selectedFile else { return }
        selectedFile = f
        auxText = nil; auxError = nil
        guard f != "SKILL.md" else { return }
        auxLoading = true
        Task {
            do { auxText = try await state.fetchFile(slug: slug, path: f) }
            catch { auxError = error.localizedDescription }
            auxLoading = false
        }
    }

    private func icon(for file: String) -> String {
        if file.hasSuffix(".md") { return "doc.text" }
        if file.hasSuffix(".sh") || file.hasSuffix(".py") || file.hasSuffix(".js") { return "terminal" }
        if file.hasSuffix(".json") || file.hasSuffix(".toml") || file.hasSuffix(".yaml") || file.hasSuffix(".yml") { return "curlybraces" }
        return "doc"
    }

    private func openOnGitHub() {
        guard !state.isDemo else { return }
        guard let repo = state.repo else { return }
        let url = URL(string: "https://github.com/\(repo.fullName)/tree/\(state.branch)/\(slug)")
        if let url { NSWorkspace.shared.open(url) }
    }

    private var copyTarget: (name: String, text: String)? {
        guard let d = detail else { return nil }
        return SkillDetail.copyTarget(selectedFile: selectedFile, auxText: auxText, markdown: d.markdown)
    }

    private var copyHelp: String {
        if let name = copyTarget?.name { return "Copy \(name)" }
        if auxLoading { return "File still loading" }
        if auxError != nil { return "Couldn't load this file" }
        return "Nothing to copy yet"
    }

    private func beginEditing() {
        guard let detail else { return }
        selectedFile = "SKILL.md"
        auxText = nil
        auxError = nil
        draft = state.draft(for: slug) ?? detail.markdown
        isEditing = true
    }

    private var isDirty: Bool {
        guard isEditing, let saved = detail?.markdown else { return false }
        return draft != saved
    }

    private func cancelEditing() {
        guard isDirty else {
            discardEditing()
            return
        }
        confirmDiscard = true
    }

    private func discardEditing() {
        isEditing = false
        draft = detail?.markdown ?? ""
        state.clearDraft(for: slug)
    }

    private func persistDraft(_ text: String) {
        guard isEditing else { return }
        state.saveDraft(text, for: slug)
    }

    private func refocusEditor() {
        DispatchQueue.main.async { editorFocused = true }
    }

    private func saveEditing() async {
        guard let current = detail, draft != current.markdown else { return }
        saving = true
        defer { saving = false }
        do {
            let summary = try await state.saveSkillMarkdown(slug, markdown: draft)
            detail = SkillDetail(
                slug: slug,
                name: summary.name,
                description: summary.description,
                markdown: draft,
                files: current.files)
            isEditing = false
            state.clearDraft(for: slug)
        } catch {
            state.showToast("Save failed: \(error.localizedDescription)", .error)
        }
    }

    private func load() async {
        loading = true; error = nil; isEditing = false; saving = false
        do {
            let fetched = try await state.fetchDetail(slug)
            detail = fetched
            if let saved = state.draft(for: slug), saved != fetched.markdown {
                draft = saved
                selectedFile = "SKILL.md"
                isEditing = true
            } else {
                state.clearDraft(for: slug)
            }
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}

private extension View {
    /// Disabled controls do not receive hover, so a reason tooltip has to
    /// live on a clear overlay that does.
    @ViewBuilder func hoverHelp(_ text: String, disabled: Bool) -> some View {
        if disabled {
            overlay {
                Color.clear
                    .contentShape(Rectangle())
                    .environment(\.isEnabled, true)
                    .help(text)
                    .accessibilityHidden(true)
            }
        } else {
            help(text)
        }
    }
}

/// Width constants for the Browse detail pane.
enum DetailLayout {
    /// Below this detail-pane width the file rail collapses into a menu and
    /// header actions go icon-only.
    static let compactWidth: CGFloat = 510
    /// Max line length for the markdown reading column.
    static let readingWidth: CGFloat = 740
    /// Fixed width of the file rail on wide layouts.
    static let fileRailWidth: CGFloat = 208
}
