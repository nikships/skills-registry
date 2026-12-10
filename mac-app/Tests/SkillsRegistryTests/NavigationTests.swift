import AppKit
import XCTest
import SkillsRegistryCore
@testable import SkillsRegistry

final class NavigationTests: XCTestCase {
    func testSidebarSectionsAndShortcutOrder() {
        XCTAssertEqual(NavSection.allCases.map(\.rawValue), ["Browse", "Add", "Import", "Settings"])
    }

    func testAccentThemeRawValuesPreservedAndDefaultIsBlue() {
        XCTAssertEqual(
            Set(AccentTheme.allCases.map(\.rawValue)),
            Set(["blue", "violet", "green", "pink", "amber"])
        )
        XCTAssertEqual(AccentTheme.allCases.first, .blue)
    }

    func testAppLogoIsMissingFromTestBundle() {
        XCTAssertNil(AppLogoView.loadImage(from: Bundle(for: NavigationTests.self)))
    }

    func testPackagedAppLogoDecodes() throws {
        XCTAssertTrue(FileManager.default.fileExists(atPath: appLogoURL.path))
        let image = try XCTUnwrap(NSImage(contentsOf: appLogoURL))
        XCTAssertTrue(image.isValid)
        XCTAssertGreaterThan(image.size.width, 0)
        XCTAssertGreaterThan(image.size.height, 0)
    }

    func testAppLogoLoadsFromBundleResources() throws {
        let fileManager = FileManager.default
        let bundleURL = fileManager.temporaryDirectory
            .appendingPathComponent("\(UUID().uuidString).bundle", isDirectory: true)
        let resourcesURL = bundleURL.appendingPathComponent("Contents/Resources", isDirectory: true)
        try fileManager.createDirectory(at: resourcesURL, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: bundleURL) }

        try fileManager.copyItem(at: appLogoURL, to: resourcesURL.appendingPathComponent("AppLogo.png"))
        let bundle = try XCTUnwrap(Bundle(url: bundleURL))
        let image = try XCTUnwrap(AppLogoView.loadImage(from: bundle))
        XCTAssertTrue(image.isValid)
        XCTAssertGreaterThan(image.size.width, 0)
        XCTAssertGreaterThan(image.size.height, 0)
    }

    private var appLogoURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Resources/AppLogo.png")
    }

    @MainActor
    func testThemeManagerDefaultsAndPersistenceInDemoSuite() {
        let store = DemoDefaults.store(isDemo: true)
        store.removeObject(forKey: "accentTheme")
        store.removeObject(forKey: "appearanceMode")
        defer {
            store.removeObject(forKey: "accentTheme")
            store.removeObject(forKey: "appearanceMode")
        }

        let manager = ThemeManager(demo: true)
        XCTAssertEqual(manager.accent, .blue)
        XCTAssertEqual(manager.appearance, .dark)

        manager.accent = .violet
        manager.appearance = .light

        let reloaded = ThemeManager(demo: true)
        XCTAssertEqual(reloaded.accent, .violet)
        XCTAssertEqual(reloaded.appearance, .light)
        XCTAssertEqual(reloaded.appearance.colorScheme, .light)

        reloaded.appearance = .system
        XCTAssertNil(reloaded.appearance.colorScheme)
    }

    @MainActor
    func testDemoEmptyModeStartsWithNoSkills() {
        let empty = AppState(demo: true, demoEmpty: true)
        empty.startDemo()
        XCTAssertTrue(empty.skills.isEmpty)

        let populated = AppState(demo: true, demoEmpty: false)
        populated.startDemo()
        XCTAssertFalse(populated.skills.isEmpty)
    }

    @MainActor
    func testDemoInstallMetaSkillTargetsSpecificAgentOnly() async {
        let state = AppState(demo: true)
        state.startDemo()
        // Fixture starts with .agents current and .claude missing.
        XCTAssertTrue(state.metaSkill.isInstalledAnywhere)
        XCTAssertEqual(state.metaSkill.targets.first(where: { $0.target == Agents.universal })?.state, .current)
        XCTAssertEqual(state.metaSkill.targets.first(where: { $0.target == Agents.claude })?.state, .missing)

        await state.installMetaSkill(targets: [Agents.claude])
        XCTAssertEqual(state.metaSkill.targets.first(where: { $0.target == Agents.claude })?.state, .current)
        XCTAssertEqual(state.toast?.message, "Demo mode: would install the skills-registry skill in Claude Code")
    }
}
