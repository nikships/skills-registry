import Foundation

/// Detect, install, and refresh the `skills-registry` meta-skill — the
/// generated `SKILL.md` that teaches an agent how to reach the registry. The
/// CLI's wizard writes it (`cli/internal/bootstrap/install.go:InstallSkillMd`);
/// the macOS app does the same so users who set up via the app still get the
/// gateway skill in every agent they have installed.
///
/// "Detected agents" always include the universal `.agents` target
/// (`~/.agents/skills`), plus `.claude` (`~/.claude/skills`) only when
/// `~/.claude` already exists as a directory on disk.
public enum MetaSkill {
    /// Slug of the meta-skill (matches the folder name the CLI installs into).
    public static let slug = "skills-registry"

    /// Install state of the meta-skill in one agent.
    public enum State: Sendable, Equatable {
        case missing   // no SKILL.md at the expected path
        case outdated  // present but content differs from the current template
        case current   // present and byte-identical to the current template
    }

    /// Per-agent status row.
    public struct TargetStatus: Identifiable, Hashable, Sendable {
        public var target: AgentTarget
        public var state: State
        public var path: String
        public var id: String { target.dotDir }

        public init(target: AgentTarget, state: State, path: String) {
            self.target = target
            self.state = state
            self.path = path
        }
    }

    /// Aggregate status across every detected agent.
    public struct Status: Sendable, Equatable {
        public var targets: [TargetStatus]

        public init(targets: [TargetStatus] = []) { self.targets = targets }

        public var detectedCount: Int { targets.count }
        public var installedCount: Int { targets.filter { $0.state != .missing }.count }
        public var isInstalledAnywhere: Bool { installedCount > 0 }
        public var anyMissing: Bool { targets.contains { $0.state == .missing } }
        public var anyOutdated: Bool { targets.contains { $0.state == .outdated } }
        /// True when at least one detected agent needs a fresh install or refresh.
        public var needsAction: Bool { anyMissing || anyOutdated }
    }

    /// Always includes `Agents.universal` (`.agents`), and includes
    /// `Agents.claude` (`.claude`) only when `home/.claude` exists as a
    /// directory on disk.
    public static func detectedTargets(home: String) -> [AgentTarget] {
        let fm = FileManager.default
        var out: [AgentTarget] = [Agents.universal]
        let claudeBase = (home as NSString).appendingPathComponent(Agents.claude.dotDir)
        var isDir: ObjCBool = false
        if fm.fileExists(atPath: claudeBase, isDirectory: &isDir), isDir.boolValue {
            out.append(Agents.claude)
        }
        return out
    }

    /// Absolute `<dot>/skills/skills-registry/SKILL.md` path for a target.
    public static func skillPath(for target: AgentTarget, home: String) -> String {
        let dir = target.skillsDir(home: home, cwd: home)
        return (dir as NSString).appendingPathComponent("\(slug)/SKILL.md")
    }

    /// Classify the meta-skill across every detected agent.
    public static func status(home: String, registryRepo: String) -> Status {
        let expected = SkillMdTemplate.skillMd(registryRepo: registryRepo)
        let rows = detectedTargets(home: home).map { t -> TargetStatus in
            let path = skillPath(for: t, home: home)
            let state: State
            if let existing = try? String(contentsOfFile: path, encoding: .utf8) {
                state = existing == expected ? .current : .outdated
            } else {
                state = .missing
            }
            return TargetStatus(target: t, state: state, path: path)
        }
        return Status(targets: rows)
    }

    /// Fixture status for demo mode: Universal installed and Claude Code
    /// optional/missing, so the Settings card and Home banner can render
    /// without touching the real home directory.
    public static func demoStatus() -> Status {
        Status(targets: [
            TargetStatus(
                target: Agents.universal,
                state: .current,
                path: "~/.agents/skills/skills-registry/SKILL.md"),
            TargetStatus(
                target: Agents.claude,
                state: .missing,
                path: "~/.claude/skills/skills-registry/SKILL.md"),
        ])
    }

    /// Write the current template into every detected agent that is missing or
    /// outdated (leaves `.current` ones untouched). Returns files written.
    @discardableResult
    public static func install(home: String, registryRepo: String) throws -> Int {
        try install(targets: detectedTargets(home: home), home: home, registryRepo: registryRepo)
    }

    /// Write the current template into the specified agent targets. Skips
    /// targets whose `SKILL.md` already matches unless `force` is true.
    /// Returns the number of files written.
    @discardableResult
    public static func install(
        targets: [AgentTarget],
        home: String,
        registryRepo: String,
        force: Bool = false
    ) throws -> Int {
        let expected = SkillMdTemplate.skillMd(registryRepo: registryRepo)
        let fm = FileManager.default
        var written = 0
        for target in targets {
            let path = skillPath(for: target, home: home)
            if !force,
               let existing = try? String(contentsOfFile: path, encoding: .utf8),
               existing == expected {
                continue
            }
            let dir = (path as NSString).deletingLastPathComponent
            try fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try expected.write(toFile: path, atomically: true, encoding: .utf8)
            written += 1
        }
        return written
    }
}
