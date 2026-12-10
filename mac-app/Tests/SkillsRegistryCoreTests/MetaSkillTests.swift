import XCTest
@testable import SkillsRegistryCore

final class MetaSkillTests: XCTestCase {
    private var home: String!

    override func setUpWithError() throws {
        home = NSTemporaryDirectory() + "metaskill-" + UUID().uuidString
        try FileManager.default.createDirectory(atPath: home, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(atPath: home)
    }

    private func mkAgentDir(_ dot: String) throws {
        try FileManager.default.createDirectory(
            atPath: (home as NSString).appendingPathComponent(dot),
            withIntermediateDirectories: true)
    }

    func testFreshEmptyHomeReturnsOnlyUniversal() {
        let detected = MetaSkill.detectedTargets(home: home)
        XCTAssertEqual(detected.map(\.dotDir), [".agents"])
        XCTAssertFalse(detected.contains(Agents.claude))
    }

    func testHomeWithClaudeReturnsUniversalAndClaude() throws {
        try mkAgentDir(".claude")
        let detected = MetaSkill.detectedTargets(home: home)
        XCTAssertEqual(detected.map(\.dotDir), [".agents", ".claude"])
    }

    func testIgnoresUnsupportedAgentFolders() throws {
        try mkAgentDir(".cursor")
        try mkAgentDir(".factory")
        let detected = MetaSkill.detectedTargets(home: home)
        XCTAssertEqual(detected.map(\.dotDir), [".agents"])
        XCTAssertFalse(detected.map(\.dotDir).contains(".cursor"))
        XCTAssertFalse(detected.map(\.dotDir).contains(".factory"))
        XCTAssertFalse(detected.map(\.dotDir).contains(".claude"))
    }

    func testInstallTargetsOnlyWritesSpecifiedTargets() throws {
        try mkAgentDir(".claude")
        let repo = "nikships/my-skills"

        let written = try MetaSkill.install(
            targets: [Agents.universal],
            home: home,
            registryRepo: repo)
        XCTAssertEqual(written, 1)

        let universalPath = MetaSkill.skillPath(for: Agents.universal, home: home)
        let claudePath = MetaSkill.skillPath(for: Agents.claude, home: home)
        XCTAssertTrue(FileManager.default.fileExists(atPath: universalPath))
        XCTAssertFalse(FileManager.default.fileExists(atPath: claudePath))
        XCTAssertEqual(
            try String(contentsOfFile: universalPath, encoding: .utf8),
            SkillMdTemplate.skillMd(registryRepo: repo))

        let status = MetaSkill.status(home: home, registryRepo: repo)
        XCTAssertEqual(status.detectedCount, 2)
        XCTAssertEqual(status.installedCount, 1)
        XCTAssertTrue(status.isInstalledAnywhere)
        XCTAssertTrue(status.anyMissing)
    }

    func testInstallTargetsForceRewritesCurrent() throws {
        let repo = "nikships/my-skills"
        XCTAssertEqual(
            try MetaSkill.install(targets: [Agents.universal], home: home, registryRepo: repo),
            1)
        XCTAssertEqual(
            try MetaSkill.install(targets: [Agents.universal], home: home, registryRepo: repo),
            0)
        XCTAssertEqual(
            try MetaSkill.install(targets: [Agents.universal], home: home, registryRepo: repo, force: true),
            1)
    }

    func testUniversalInstallInFreshHome() throws {
        let repo = "nikships/my-skills"

        var status = MetaSkill.status(home: home, registryRepo: repo)
        XCTAssertEqual(status.detectedCount, 1)
        XCTAssertEqual(status.installedCount, 0)
        XCTAssertFalse(status.isInstalledAnywhere)
        XCTAssertTrue(status.anyMissing)
        XCTAssertTrue(status.needsAction)

        let written = try MetaSkill.install(home: home, registryRepo: repo)
        XCTAssertEqual(written, 1)

        let path = MetaSkill.skillPath(for: Agents.universal, home: home)
        XCTAssertTrue(path.hasSuffix("/.agents/skills/skills-registry/SKILL.md"))
        let body = try String(contentsOfFile: path, encoding: .utf8)
        XCTAssertEqual(body, SkillMdTemplate.skillMd(registryRepo: repo))

        status = MetaSkill.status(home: home, registryRepo: repo)
        XCTAssertFalse(status.needsAction)
        XCTAssertEqual(status.installedCount, 1)
        XCTAssertTrue(status.isInstalledAnywhere)
    }

    func testMissingThenInstallThenCurrentWithClaude() throws {
        try mkAgentDir(".claude")
        let repo = "nikships/my-skills"

        var status = MetaSkill.status(home: home, registryRepo: repo)
        XCTAssertEqual(status.detectedCount, 2)
        XCTAssertTrue(status.anyMissing)
        XCTAssertTrue(status.needsAction)
        XCTAssertEqual(status.installedCount, 0)
        XCTAssertFalse(status.isInstalledAnywhere)

        let written = try MetaSkill.install(home: home, registryRepo: repo)
        XCTAssertEqual(written, 2)

        for target in [Agents.universal, Agents.claude] {
            let path = MetaSkill.skillPath(for: target, home: home)
            let body = try String(contentsOfFile: path, encoding: .utf8)
            XCTAssertEqual(body, SkillMdTemplate.skillMd(registryRepo: repo))
        }

        status = MetaSkill.status(home: home, registryRepo: repo)
        XCTAssertFalse(status.needsAction)
        XCTAssertEqual(status.installedCount, 2)
        XCTAssertTrue(status.isInstalledAnywhere)
    }

    func testOutdatedDetectionAndRefresh() throws {
        let repo = "nikships/my-skills"
        let path = MetaSkill.skillPath(for: Agents.universal, home: home)
        try FileManager.default.createDirectory(
            atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        try "stale content".write(toFile: path, atomically: true, encoding: .utf8)

        var status = MetaSkill.status(home: home, registryRepo: repo)
        XCTAssertTrue(status.anyOutdated)
        XCTAssertFalse(status.anyMissing)
        XCTAssertEqual(status.installedCount, 1)
        XCTAssertTrue(status.isInstalledAnywhere)

        let written = try MetaSkill.install(home: home, registryRepo: repo)
        XCTAssertEqual(written, 1)

        status = MetaSkill.status(home: home, registryRepo: repo)
        XCTAssertFalse(status.needsAction)
    }

    func testCurrentSkillIsNotRewritten() throws {
        try mkAgentDir(".claude")
        let repo = "nikships/my-skills"
        _ = try MetaSkill.install(home: home, registryRepo: repo)
        // Second install should write nothing — everything is already current.
        let written = try MetaSkill.install(home: home, registryRepo: repo)
        XCTAssertEqual(written, 0)
    }

    func testDemoStatusFixture() {
        let status = MetaSkill.demoStatus()
        XCTAssertEqual(status.detectedCount, 2)
        XCTAssertEqual(status.installedCount, 1)
        XCTAssertTrue(status.isInstalledAnywhere)
        XCTAssertEqual(status.targets[0].target, Agents.universal)
        XCTAssertEqual(status.targets[0].state, .current)
        XCTAssertEqual(status.targets[0].path, "~/.agents/skills/skills-registry/SKILL.md")
        XCTAssertEqual(status.targets[1].target, Agents.claude)
        XCTAssertEqual(status.targets[1].state, .missing)
        XCTAssertEqual(status.targets[1].path, "~/.claude/skills/skills-registry/SKILL.md")
    }
}
