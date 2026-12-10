import Foundation

/// One supported AI-tool dot-folder in the macOS app (`.agents` or `.claude`).
public struct AgentTarget: Hashable, Sendable {
    public var dotDir: String   // e.g. ".claude"
    public var display: String  // e.g. "Claude Code"
    public var universal: Bool  // project-local, always relevant
    public var underHome: Bool  // install path under $HOME vs cwd

    public init(dotDir: String, display: String, universal: Bool = false, underHome: Bool = true) {
        self.dotDir = dotDir
        self.display = display
        self.universal = universal
        self.underHome = underHome
    }

    /// Absolute `<dot>/skills` directory for this target.
    public func skillsDir(home: String, cwd: String) -> String {
        let base = underHome ? home : cwd
        return base + "/" + dotDir + "/skills"
    }
}

public enum Agents {
    /// Every known target, sorted (universal first, then by display name).
    public static func all() -> [AgentTarget] {
        known.sorted { a, b in
            if a.universal != b.universal { return a.universal }
            return a.display < b.display
        }
    }

    /// Just the dot-dir names — used to enumerate candidate source folders.
    public static func dotDirs() -> [String] { known.map(\.dotDir) }

    /// Case-insensitive substring filter over display name + dot-dir, used by
    /// the agent picker. A blank query matches everything.
    public static func matching(_ targets: [AgentTarget], query: String) -> [AgentTarget] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return targets }
        return targets.filter {
            $0.display.lowercased().contains(q) || $0.dotDir.lowercased().contains(q)
        }
    }

    public static let universal = known[0]
    public static let claude = known[1]

    static let known: [AgentTarget] = [
        AgentTarget(dotDir: ".agents", display: "Universal", universal: true, underHome: false),
        AgentTarget(dotDir: ".claude", display: "Claude Code", universal: false, underHome: true),
    ]
}
