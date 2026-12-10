import SwiftUI
import MarkdownUI

extension MarkdownUI.Theme {
    /// Adaptive Luminous markdown theme for rendering SKILL.md. Computed so
    /// link/code accents follow the active `AccentTheme` and Dark/Light mode.
    static var brand: MarkdownUI.Theme {
        MarkdownUI.Theme()
        .text {
            ForegroundColor(Brand.fg2)
            FontSize(14.5)
        }
        .code {
            FontFamilyVariant(.monospaced)
            FontSize(.em(0.86))
            ForegroundColor(Brand.accentInk)
            BackgroundColor(Brand.surfaceWarm)
        }
        .strong { FontWeight(.semibold); ForegroundColor(Brand.fg) }
        .link { ForegroundColor(Brand.accentInk) }
        .heading1 { configuration in
            VStack(alignment: .leading, spacing: 0) {
                configuration.label
                    .relativePadding(.bottom, length: .em(0.3))
                    .markdownMargin(top: 24, bottom: 14)
                    .markdownTextStyle { FontWeight(.semibold); FontSize(.em(1.8)); ForegroundColor(Brand.fg) }
                Divider().overlay(Brand.borderSoft)
            }
        }
        .heading2 { configuration in
            VStack(alignment: .leading, spacing: 0) {
                configuration.label
                    .relativePadding(.bottom, length: .em(0.28))
                    .markdownMargin(top: 22, bottom: 12)
                    .markdownTextStyle { FontWeight(.semibold); FontSize(.em(1.4)); ForegroundColor(Brand.fg) }
                Divider().overlay(Brand.borderSoft)
            }
        }
        .heading3 { configuration in
            configuration.label
                .markdownMargin(top: 18, bottom: 8)
                .markdownTextStyle { FontWeight(.semibold); FontSize(.em(1.18)); ForegroundColor(Brand.fg) }
        }
        .heading4 { configuration in
            configuration.label
                .markdownMargin(top: 16, bottom: 6)
                .markdownTextStyle { FontWeight(.semibold); ForegroundColor(Brand.fg) }
        }
        .paragraph { configuration in
            configuration.label
                .fixedSize(horizontal: false, vertical: true)
                .relativeLineSpacing(.em(0.32))
                .markdownMargin(top: 0, bottom: 14)
        }
        .blockquote { configuration in
            let shape = RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
            HStack(spacing: 0) {
                Capsule()
                    .fill(Brand.accentGradient)
                    .frame(width: 3)
                    .padding(.vertical, 6)
                    .padding(.leading, 8)
                configuration.label
                    .markdownTextStyle { ForegroundColor(Brand.muted) }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Brand.surfaceWarm.opacity(0.65))
            .clipShape(shape)
            .fixedSize(horizontal: false, vertical: true)
            .markdownMargin(top: 4, bottom: 14)
        }
        .codeBlock { configuration in
            let shape = RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
            ScrollView(.horizontal, showsIndicators: false) {
                configuration.label
                    .fixedSize(horizontal: false, vertical: true)
                    .relativeLineSpacing(.em(0.26))
                    .markdownTextStyle { FontFamilyVariant(.monospaced); FontSize(.em(0.85)); ForegroundColor(Brand.fg2) }
                    .padding(16)
            }
            .background(Brand.surfaceWarm)
            .overlay(shape.strokeBorder(Brand.border, lineWidth: 1))
            .clipShape(shape)
            .markdownMargin(top: 4, bottom: 16)
        }
        .listItem { configuration in
            configuration.label.markdownMargin(top: .em(0.24))
        }
        .table { configuration in
            configuration.label
                .fixedSize(horizontal: false, vertical: true)
                .markdownTableBorderStyle(.init(color: Brand.border))
                .markdownTableBackgroundStyle(.alternatingRows(Brand.surface, Brand.surfaceWarm))
                .markdownMargin(top: 4, bottom: 16)
        }
        .tableCell { configuration in
            configuration.label
                .markdownTextStyle {
                    if configuration.row == 0 { FontWeight(.semibold); ForegroundColor(Brand.fg) }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 7)
                .padding(.horizontal, 12)
        }
        .thematicBreak {
            Divider().overlay(Brand.borderSoft).markdownMargin(top: 20, bottom: 20)
        }
    }
}
