import XCTest
@testable import SkillsRegistryCore

final class AgentsTests: XCTestCase {
    func testAllTargetsAreUniversalAndClaudeOnly() {
        XCTAssertEqual(Agents.all().map(\.dotDir), [".agents", ".claude"])
        XCTAssertEqual(Agents.dotDirs(), [".agents", ".claude"])
    }

    func testStaticConvenienceConstants() {
        XCTAssertEqual(Agents.universal.dotDir, ".agents")
        XCTAssertEqual(Agents.universal.display, "Universal")
        XCTAssertTrue(Agents.universal.universal)
        XCTAssertFalse(Agents.universal.underHome)

        XCTAssertEqual(Agents.claude.dotDir, ".claude")
        XCTAssertEqual(Agents.claude.display, "Claude Code")
        XCTAssertFalse(Agents.claude.universal)
        XCTAssertTrue(Agents.claude.underHome)
    }

    func testBlankQueryMatchesEverything() {
        let targets = Agents.all()
        XCTAssertEqual(Agents.matching(targets, query: "").count, 2)
        XCTAssertEqual(Agents.matching(targets, query: "   ").count, 2)
    }

    func testMatchesDisplayNameCaseInsensitively() {
        let targets = Agents.all()
        XCTAssertEqual(Agents.matching(targets, query: "claude").map(\.dotDir), [".claude"])
        XCTAssertEqual(Agents.matching(targets, query: "UNIVERSAL").map(\.dotDir), [".agents"])
    }

    func testMatchesDotDir() {
        let targets = Agents.all()
        XCTAssertEqual(Agents.matching(targets, query: ".agents").map(\.dotDir), [".agents"])
        XCTAssertEqual(Agents.matching(targets, query: ".claude").map(\.dotDir), [".claude"])
    }

    func testNoMatchYieldsEmpty() {
        let targets = Agents.all()
        XCTAssertTrue(Agents.matching(targets, query: "cursor").isEmpty)
        XCTAssertTrue(Agents.matching(targets, query: "zencoder").isEmpty)
    }

    func testSurroundingWhitespaceIsIgnored() {
        let targets = Agents.all()
        XCTAssertEqual(Agents.matching(targets, query: "  claude ").map(\.dotDir), [".claude"])
    }
}
