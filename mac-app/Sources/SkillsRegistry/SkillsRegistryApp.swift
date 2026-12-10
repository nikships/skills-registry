import SwiftUI
import SkillsRegistryCore

@main
struct SkillsRegistryApp: App {
    @StateObject private var state: AppState
    @StateObject private var theme = ThemeManager()
    @StateObject private var updater = UpdaterManager()

    init() {
        let args = ProcessInfo.processInfo.arguments
        let env = ProcessInfo.processInfo.environment
        let demo = args.contains("--demo")
            || args.contains("--demo-setup")
            || args.contains("--demo-setup-loading")
            || env["SKILLS_APP_DEMO"] == "1"
            || env["SKILLS_APP_DEMO_SETUP"] == "1"
            || env["SKILLS_APP_DEMO_SETUP"] == "loading"
            || args.contains("--demo-empty")
            || env["SKILLS_APP_DEMO_EMPTY"] == "1"
        // Screenshot-only: paints the first Browse row in the hover state.
        // Ignored unless demo mode is also on, so a real launch never uses it.
        let hoverPreview = demo && (args.contains("--demo-hover")
            || env["SKILLS_APP_DEMO_HOVER"] == "1")
        // Demo-only: start with an empty registry to exercise the welcome card.
        let demoEmpty = args.contains("--demo-empty")
            || env["SKILLS_APP_DEMO_EMPTY"] == "1"
        let preview: AuthPreview?
        if args.contains("--demo-auth-expired") {
            preview = .expired
        } else if args.contains("--demo-auth-offline") {
            preview = .offline
        } else {
            preview = nil
        }
        let setup: DemoSetup
        if args.contains("--demo-setup-loading") || env["SKILLS_APP_DEMO_SETUP"] == "loading" {
            setup = .loading
        } else if args.contains("--demo-setup") || env["SKILLS_APP_DEMO_SETUP"] == "1" {
            setup = .loaded
        } else {
            setup = .none
        }
        _state = StateObject(wrappedValue: AppState(
            demo: demo, authPreview: preview, demoSetup: setup,
            demoHoverPreview: hoverPreview, demoEmpty: demoEmpty))
        _theme = StateObject(wrappedValue: ThemeManager(demo: demo))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .environmentObject(theme)
                .environmentObject(updater)
                .frame(minWidth: 940, minHeight: 620)
                .background(Brand.bg)
                .task { await state.bootstrap() }
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: false))
        .defaultSize(width: 1120, height: 740)
        .commands {
            CommandGroup(after: .appInfo) {
                CheckForUpdatesCommand(updater: updater)
            }
            // App command layer (design-a11y-4): per-pane search + refresh and
            // section switching, driven by AppState so it needs no focus.
            CommandMenu("Navigate") {
                AppCommands(state: state)
            }
        }
    }
}

/// Top-level router: switches on the auth/setup phase and overlays toasts.
struct RootView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var theme: ThemeManager
    @EnvironmentObject var updater: UpdaterManager

    var body: some View {
        ZStack {
            Brand.bg.ignoresSafeArea()
            phaseContent
                // Rebuild the palette-dependent tree when the accent changes,
                // without re-running the root `bootstrap` task.
                .id(theme.accent)
        }
        .preferredColorScheme(theme.appearance.colorScheme)
        .toastOverlay(state.toast)
        .onChange(of: updater.lastCheckFailure) { _, failure in
            if let failure {
                state.showToast("App update check failed: \(failure.message)", .error)
            }
        }
        .sheet(isPresented: Binding(
            get: { state.deviceCode != nil || state.authInProgress },
            set: { if !$0 { state.cancelLogin() } }
        )) {
            DeviceCodeSheet()
                .environmentObject(state)
                .environmentObject(theme)
                .preferredColorScheme(theme.appearance.colorScheme)
        }
        .tint(Brand.accent)
        .foregroundStyle(Brand.fg)
    }

    @ViewBuilder private var phaseContent: some View {
        switch state.phase {
        case .loading:
            LoadingView()
        case .signedOut:
            LoginView()
        case .setup:
            SetupView()
        case .ready:
            HomeView()
        }
    }
}

struct LoadingView: View {
    var body: some View {
        ZStack {
            LumenWash(placement: .center, intensity: 0.75)
            LumenThinkingOrb(size: 48, label: "Loading…")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
