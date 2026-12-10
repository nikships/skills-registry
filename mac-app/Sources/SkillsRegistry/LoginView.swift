import SwiftUI
import AppKit
import SkillsRegistryCore

struct LoginView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        ZStack {
            LumenWash(placement: .center, intensity: 0.9)
                .ignoresSafeArea()

            HStack(spacing: 0) {
                // Left: editorial Luminous hero
                VStack(alignment: .leading, spacing: 24) {
                    Wordmark(size: 20)
                        .padding(.top, 8)

                    Spacer()

                    ZStack {
                        Circle()
                            .fill(Brand.accentGlow.opacity(0.24))
                            .frame(width: 96, height: 96)
                            .blur(radius: 22)
                        AppLogoView(size: 64)
                    }
                    .padding(.bottom, 4)

                    Text("Your skills,\neverywhere your\nagents are.")
                        .font(.system(size: 42, weight: .semibold))
                        .tracking(-0.8)
                        .lineSpacing(2)
                        .foregroundStyle(Brand.fg)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("One GitHub-backed registry for the skills your coding agents share. Browse, publish, and import from a calm native app.")
                        .font(.system(size: 15))
                        .foregroundStyle(Brand.muted)
                        .frame(maxWidth: 380, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer()

                    HStack(spacing: 10) {
                        featureChip("magnifyingglass", "Fuzzy search")
                        featureChip("doc.richtext", "Rich markdown")
                        featureChip("arrow.up.circle", "1-click publish")
                    }
                }
                .padding(48)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

                // Right: elevated sign-in card
                VStack {
                    Spacer()
                    Card(padding: 28, cornerRadius: Radius.lg) {
                        VStack(alignment: .leading, spacing: 18) {
                            Eyebrow(text: "Sign in")
                            Text("Connect your GitHub account")
                                .font(.system(size: 20, weight: .semibold))
                                .tracking(-0.2)
                                .foregroundStyle(Brand.fg)
                            Text("We open GitHub in your browser to authorize Skills Registry. No passwords, no tokens to paste.")
                                .font(.system(size: 13))
                                .foregroundStyle(Brand.muted)
                                .fixedSize(horizontal: false, vertical: true)

                            Button {
                                state.beginLogin()
                            } label: {
                                HStack(spacing: 8) {
                                    GitHubMark()
                                    Text("Sign in with GitHub")
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(PrimaryButtonStyle())
                            .keyboardShortcut(.defaultAction)
                            .accessibilityIdentifier("signInWithGitHub")

                            if let err = state.authError {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(err)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(Brand.danger)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .accessibilityIdentifier("authErrorMessage")
                                    if let detail = state.authDetail {
                                        Text(detail)
                                            .font(Brand.monoSized(11))
                                            .foregroundStyle(Brand.meta)
                                            .fixedSize(horizontal: false, vertical: true)
                                            .textSelection(.enabled)
                                            .accessibilityIdentifier("authErrorDetail")
                                    }
                                    if state.authRetryable {
                                        Button {
                                            Task { await state.bootstrap() }
                                        } label: {
                                            Label("Retry", systemImage: "arrow.clockwise")
                                                .frame(maxWidth: .infinity)
                                        }
                                        .buttonStyle(GhostButtonStyle())
                                        .accessibilityIdentifier("retryAuth")
                                    }
                                }
                            }

                            Divider().overlay(Brand.borderSoft)
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Brand.success)
                                    .padding(.top, 1)
                                Text("Only accesses repos where you install the app — you approve each one on GitHub.")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(Brand.muted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .frame(width: 368)
                    Spacer()
                }
                .frame(width: 448)
            }
        }
    }

    private func featureChip(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Brand.accent)
            Text(text)
                .font(Brand.monoSized(11))
                .foregroundStyle(Brand.fg2)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background(Brand.surface.opacity(0.85))
        .overlay(Capsule().strokeBorder(Brand.border, lineWidth: 1))
        .clipShape(Capsule())
    }
}

struct DeviceCodeSheet: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        ZStack {
            LumenWash(placement: .top, intensity: 0.7)

            VStack(spacing: 20) {
                Wordmark(size: 16)

                if let code = state.deviceCode {
                    Text("Authorize in your browser")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(Brand.fg)
                    Text("We opened GitHub and copied your code. Paste it there to finish signing in.")
                        .font(.system(size: 13))
                        .foregroundStyle(Brand.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    let codeShape = RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                    Text(code.userCode)
                        .font(Brand.monoSized(32, weight: .bold))
                        .tracking(8)
                        .foregroundStyle(Brand.accentGradient)
                        .padding(.vertical, 18)
                        .padding(.horizontal, 24)
                        .frame(maxWidth: .infinity)
                        .background(Brand.surface)
                        .overlay(codeShape.strokeBorder(Brand.accent.opacity(0.28), lineWidth: 1))
                        .clipShape(codeShape)
                        .accessibilityIdentifier("deviceUserCode")

                    HStack(spacing: 10) {
                        Button {
                            Clipboard.copy(code.userCode)
                        } label: {
                            Label("Copy code", systemImage: "doc.on.doc").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GhostButtonStyle())

                        Button {
                            NSWorkspace.shared.open(code.verificationURI)
                        } label: {
                            Label("Open GitHub", systemImage: "arrow.up.right.square").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }

                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small).tint(Brand.accent)
                        Text("Waiting for authorization…")
                            .font(Brand.monoSized(12))
                            .foregroundStyle(Brand.muted)
                    }
                } else {
                    LumenThinkingOrb(size: 42, label: "Requesting a device code…")
                        .padding(.vertical, 16)
                }

                Button("Cancel") { state.cancelLogin() }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.cancelAction)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Brand.muted)
            }
            .padding(32)
        }
        .frame(width: 420)
        .background(Brand.bg)
    }
}
