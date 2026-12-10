import SwiftUI
import SkillsRegistryCore

/// Compact, uncluttered location picker used by "Install" (registry skill →
/// local) and "Add" (external source → publish + optional install).
///
/// Displays only the two supported locations as interactive cards:
///  • Universal (`~/.agents/skills`) — recommended for nearly all coding agents
///  • Claude Code (`~/.claude/skills`) — optional, for Claude Code users
///
/// Smart non-pushy default selection:
///  • When `emptyConfirmLabel == nil` (direct Install from Skill Detail),
///    Universal (`.agents`) is pre-selected so installing is one click.
///    `.claude` is never pre-selected.
///  • When `emptyConfirmLabel != nil` (Add flow), nothing is pre-selected so
///    the registry-only "Publish" security-gate default is preserved.
struct AgentPickerSheet: View {
    let title: String
    let subtitle: String
    let confirmLabel: String
    var emptyConfirmLabel: String?
    let onConfirm: ([AgentTarget]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<String> = []
    @State private var targets: [AgentTarget] = []

    private var home: String { FileManager.default.homeDirectoryForCurrentUser.path }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider().overlay(Brand.borderSoft)
            cards
            Divider().overlay(Brand.borderSoft)
            footer
        }
        .frame(width: 440)
        .background(Brand.bg)
        .onAppear(perform: load)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow(text: "Install location")
            Text(title)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Brand.fg)
            Text(subtitle)
                .font(.system(size: 12.5))
                .foregroundStyle(Brand.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
    }

    private var cards: some View {
        VStack(spacing: 10) {
            ForEach(targets, id: \.dotDir) { target in
                locationCard(target)
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
    }

    private func locationCard(_ target: AgentTarget) -> some View {
        let isSelected = selected.contains(target.dotDir)
        let shape = RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
        return Button {
            if isSelected {
                selected.remove(target.dotDir)
            } else {
                selected.insert(target.dotDir)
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
                        Text(target.display)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(Brand.fg)
                        if target.universal {
                            badge("Recommended", tint: Brand.accentInk)
                        } else if folderExists(target) {
                            badge("detected", tint: Brand.success)
                        }
                        Spacer()
                    }
                    Text("~/\(target.dotDir)/skills")
                        .font(Brand.monoSized(11))
                        .foregroundStyle(Brand.accentInk)
                    Text(description(for: target))
                        .font(.system(size: 12))
                        .foregroundStyle(Brand.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected ? Brand.surfaceRaised : Brand.surface)
            .overlay(
                shape.strokeBorder(
                    isSelected ? Brand.accent.opacity(0.45) : Brand.border,
                    lineWidth: isSelected ? 1.5 : 1
                )
            )
            .clipShape(shape)
            .contentShape(shape)
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityIdentifier("agent-\(target.dotDir)")
        .animation(.easeOut(duration: 0.14), value: isSelected)
    }

    private func badge(_ text: String, tint: Color) -> some View {
        Text(text)
            .font(Brand.monoSized(10, weight: .medium))
            .foregroundStyle(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(tint.opacity(0.12))
            .clipShape(Capsule())
    }

    private func description(for target: AgentTarget) -> String {
        if target.universal {
            return "Works with Cursor, Codex, Factory, Windsurf, Goose, and most coding agents."
        }
        return "Optional — for Claude Code users."
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if !selected.isEmpty {
                Text("\(selected.count) selected")
                    .font(Brand.monoSized(11))
                    .foregroundStyle(Brand.meta)
            }
            Spacer()
            Button("Cancel") { dismiss() }
                .buttonStyle(GhostButtonStyle())
                .keyboardShortcut(.cancelAction)
            Button {
                onConfirm(targets.filter { selected.contains($0.dotDir) })
                dismiss()
            } label: {
                Text(selected.isEmpty ? (emptyConfirmLabel ?? confirmLabel) : confirmLabel)
            }
            .buttonStyle(PrimaryButtonStyle())
            .keyboardShortcut(.defaultAction)
            .disabled(selected.isEmpty && emptyConfirmLabel == nil)
            .accessibilityIdentifier("agentPickerConfirm")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    private func load() {
        targets = Agents.all().filter { $0.underHome || $0.universal }
        if emptyConfirmLabel == nil {
            selected = [Agents.universal.dotDir]
        } else {
            selected = []
        }
    }

    private func folderExists(_ target: AgentTarget) -> Bool {
        let base = (home as NSString).appendingPathComponent(target.dotDir)
        var isDir: ObjCBool = false
        return FileManager.default.fileExists(atPath: base, isDirectory: &isDir) && isDir.boolValue
    }
}
