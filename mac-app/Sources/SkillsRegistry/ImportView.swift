import SwiftUI
import SkillsRegistryCore

struct ImportView: View {
    @EnvironmentObject var state: AppState
    @State private var importing = false
    @State private var progress: (Int, Int) = (0, 0)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            head
            Divider().overlay(Brand.borderSoft)
            body0
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Brand.bg)
        // Import has no search field, so Cmd-R rescans the local folders.
        .onChange(of: state.refreshRequest) { rescan() }
        .task { if !state.importPane.scanned { rescan() } }
    }

    private var head: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow(text: "Bulk import")
            Text("Import local skills")
                .font(.system(size: 24, weight: .semibold))
                .tracking(-0.3)
                .foregroundStyle(Brand.fg)
            Text("Skills found in ~/.agents/skills and ~/.claude/skills not yet in your registry. Select the ones to publish in a single commit.")
                .font(.system(size: 13.5))
                .foregroundStyle(Brand.muted)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button { rescan() } label: { Label("Rescan", systemImage: "arrow.clockwise") }
                    .buttonStyle(GhostButtonStyle(compact: true))
                if !state.importPane.locals.isEmpty {
                    Button {
                        state.importPane.selected = state.importPane.selected.count == state.importPane.locals.count
                            ? []
                            : Set(state.importPane.locals.map(\.slug))
                    } label: {
                        Text(state.importPane.selected.count == state.importPane.locals.count ? "Deselect all" : "Select all")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Brand.accentInk)
                    .font(.system(size: 12.5, weight: .medium))
                }
                Spacer()
                Button {
                    runImport()
                } label: {
                    HStack(spacing: 8) {
                        if importing { ProgressView().controlSize(.small) }
                        Text(importing
                             ? "Importing \(progress.0)/\(progress.1)…"
                             : "Import \(state.importPane.selected.count) selected")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(compact: true))
                .disabled(state.importPane.selected.isEmpty || importing)
                .accessibilityIdentifier("importSelected")
            }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 22)
    }

    @ViewBuilder private var body0: some View {
        if state.importPane.locals.isEmpty {
            if !state.importPane.scanned {
                VStack {
                    Spacer()
                    LumenThinkingOrb(size: 40, label: "Scanning ~/.agents and ~/.claude…")
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                EmptyState(
                    icon: "checkmark.seal",
                    title: "Nothing to import",
                    subtitle: "Every skill in ~/.agents/skills and ~/.claude/skills is already in your registry.",
                    showWash: true
                )
            }
        } else {
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(state.importPane.locals) { sk in
                        row(sk)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 18)
            }
        }
    }

    private func row(_ sk: LocalSkill) -> some View {
        let isSelected = state.importPane.selected.contains(sk.slug)
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button {
            if isSelected {
                state.importPane.selected.remove(sk.slug)
            } else {
                state.importPane.selected.insert(sk.slug)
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
                    Text(sk.folder)
                        .font(Brand.monoSized(10.5))
                        .foregroundStyle(Brand.meta)
                        .lineLimit(1)
                        .truncationMode(.middle)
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

    private func rescan() {
        state.importPane = state.importPane.rescanned(state.scanLocal())
    }

    private func runImport() {
        let chosen = state.importPane.locals.filter { state.importPane.selected.contains($0.slug) }
        guard !chosen.isEmpty else { return }
        importing = true
        progress = (0, chosen.count)
        Task {
            await state.importSkills(chosen) { done, total in
                Task { @MainActor in self.progress = (done, total) }
            }
            importing = false
            rescan()
        }
    }
}
