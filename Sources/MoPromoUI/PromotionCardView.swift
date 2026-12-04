#if canImport(SwiftUI)
import MoPromo
import Foundation
import SwiftUI

/// Shared native composition; semantic fonts/colors still come from each app's design owner.
@MainActor
public struct PromotionCardView: View {
    public struct Style {
        let ink: Color
        let secondaryInk: Color
        let surface: Color
        let rule: Color
        let accent: Color
        let title: Font
        let body: Font
        let caption: Font
        let inset: CGFloat
        let radius: CGFloat

        public init(ink: Color, secondaryInk: Color, surface: Color, rule: Color, accent: Color,
                    title: Font, body: Font, caption: Font, inset: CGFloat, radius: CGFloat) {
            self.ink = ink; self.secondaryInk = secondaryInk; self.surface = surface; self.rule = rule
            self.accent = accent; self.title = title; self.body = body; self.caption = caption
            self.inset = inset; self.radius = radius
        }

        public static var standard: Self {
            Self(ink: .primary, secondaryInk: .secondary, surface: .secondary.opacity(0.08),
                 rule: .secondary.opacity(0.15), accent: .accentColor,
                 title: .headline, body: .subheadline, caption: .caption,
                 inset: 16, radius: 16)
        }
    }

    /// A live placement requires both explicit open and information/report entry actions.
    public enum Presentation {
        case preview
        case advertisement(open: (PromotionCard) -> Void, about: (PromotionCard) -> Void)
    }

    private let sourceCard: PromotionCard
    private let language: String
    private let style: Style
    private let presentation: Presentation
    private let sourceIcon: Image?
    private let sourceArtwork: Image?
    private let layoutPolicy: PromotionLayoutPolicy
    private let iconRenderer: PromotionIconRenderer?
    private let creativeRenderer: PromotionCreativeRenderer?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let onRenderingFailure: (any Error) -> Void
    @State private var interaction: Interaction?
    private var card: PromotionCard { interaction?.card ?? sourceCard }
    private var icon: Image? { interaction.map(\.icon) ?? sourceIcon }
    private var artwork: Image? { interaction.map(\.artwork) ?? sourceArtwork }

    private struct Interaction {
        let card: PromotionCard
        let icon: Image?
        let artwork: Image?
    }

    public init(card: PromotionCard, language: String, style: Style,
                presentation: Presentation, icon: Image? = nil, artwork: Image? = nil,
                layoutPolicy: PromotionLayoutPolicy = .catalog,
                iconRenderer: PromotionIconRenderer? = nil,
                creativeRenderer: PromotionCreativeRenderer? = nil,
                onRenderingFailure: @escaping (any Error) -> Void = { _ in }) {
        self.sourceCard = card
        self.language = Locale(identifier: language).language.languageCode?.identifier ?? "en"
        self.style = style
        self.presentation = presentation; self.sourceIcon = icon; self.sourceArtwork = artwork
        self.layoutPolicy = layoutPolicy; self.iconRenderer = iconRenderer
        self.creativeRenderer = creativeRenderer
        self.onRenderingFailure = onRenderingFailure
    }

    public var body: some View {
        let displayedCard = card
        ZStack(alignment: .topTrailing) {
            if case let .advertisement(open, _) = presentation, card.destinationURL != nil {
                Button { open(displayedCard) } label: { creative }
                    .buttonStyle(PromotionPressStyle { pressed in
                        if pressed {
                            interaction = Interaction(card: displayedCard, icon: icon, artwork: artwork)
                        } else {
                            interaction = nil
                        }
                    })
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: card.title + ", " + card.description + ", " + adAttribution))
                    .accessibilityHint(Text(verbatim: actionDescription))
                    .accessibilityIdentifier("promotion.open")
            } else {
                creative
            }
            if case let .advertisement(_, about) = presentation {
                Button { about(displayedCard) } label: {
                    Image(systemName: "info.circle")
                        .font(style.caption)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(style.secondaryInk)
                .accessibilityLabel(Text(verbatim: informationTitle))
                .accessibilityIdentifier("promotion.information")
                .padding(4)
            }
        }
        .background(style.surface, in: RoundedRectangle(cornerRadius: style.radius))
        .overlay {
            RoundedRectangle(cornerRadius: style.radius)
                .strokeBorder(style.rule.opacity(0.7), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: style.radius))
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private var creative: some View {
        if let creativeRenderer, creativeRenderer.supports(card, language: language), dynamicTypeSize <= .large {
            ViewThatFits(in: .horizontal) {
                storyCreative(creativeRenderer).frame(minWidth: 320)
                catalogCreative
            }
        } else {
            catalogCreative
        }
    }

    private func storyCreative(_ renderer: PromotionCreativeRenderer) -> some View {
        ZStack(alignment: .topLeading) {
            renderer.view(.init(card: card, language: language, icon: icon, artwork: artwork, style: style,
                                isPressed: interaction != nil, failure: onRenderingFailure))
                .allowsHitTesting(false).accessibilityHidden(true)
            HStack(alignment: .center, spacing: 6) {
                if let icon {
                    icon.resizable().scaledToFit().frame(width: 14, height: 14)
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                }
                Text(verbatim: card.title).font(style.caption.weight(.semibold)).foregroundStyle(style.ink)
                Text(verbatim: adAttribution).font(style.caption).foregroundStyle(style.secondaryInk)
            }
            .padding(.leading, style.inset).padding(.trailing, 48).padding(.top, style.inset * 0.5)
            .allowsHitTesting(false).accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity).frame(height: 88)
        .clipped().contentShape(Rectangle())
    }

    @ViewBuilder private var catalogCreative: some View {
        switch layoutPolicy == .compact ? .compact : card.layout {
        case .compact:
            HStack(alignment: .center, spacing: 12) {
                appIcon(size: 42)
                VStack(alignment: .leading, spacing: 4) {
                    identity
                    Text(verbatim: card.description)
                        .font(style.body).foregroundStyle(style.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(style.inset)
            .padding(.trailing, 30)
            .frame(maxWidth: .infinity, minHeight: 88, alignment: .leading)
            .contentShape(Rectangle())
        case .editorial:
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 9) { appIcon(size: 28); identity }
                    .padding(.trailing, 32)
                HStack(alignment: .bottom, spacing: 16) {
                    Text(verbatim: card.description)
                        .font(style.title).foregroundStyle(style.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    destinationMark
                }
            }
            .padding(style.inset)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        case .visual:
            VStack(alignment: .leading, spacing: 0) {
                if let artwork {
                    artwork.resizable().scaledToFill()
                        .frame(height: 156).frame(maxWidth: .infinity)
                        .clipped().accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 9) { appIcon(size: 28); identity }
                        .padding(.trailing, artwork == nil ? 32 : 0)
                    HStack(alignment: .bottom, spacing: 16) {
                        Text(verbatim: card.description)
                            .font(style.body).foregroundStyle(style.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        destinationMark
                    }
                }
                .padding(style.inset)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
    }

    private var identity: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: card.title).font(style.body.weight(.semibold)).foregroundStyle(style.ink)
            Text(verbatim: adAttribution).font(style.caption).foregroundStyle(style.secondaryInk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func appIcon(size: CGFloat) -> some View {
        if let icon {
            Group {
                if let iconRenderer {
                    iconRenderer.view(.init(card: card, image: icon, size: size, ink: style.ink,
                                            isPressed: interaction != nil, failure: onRenderingFailure))
                } else {
                    icon.resizable().scaledToFit()
                }
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.23))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private var destinationMark: some View {
        Image(systemName: "arrow.up.right")
            .font(style.body.weight(.semibold)).foregroundStyle(style.accent)
            .accessibilityHidden(true)
    }

    private var adAttribution: String {
        switch (presentation, language) {
        case (.preview, "ko"): "광고 · 시안"
        case (.preview, "ja"): "広告 · プレビュー"
        case (.preview, _): "Ad · Preview"
        case (.advertisement, "ko"): "광고"
        case (.advertisement, "ja"): "広告"
        case (.advertisement, _): "Ad"
        }
    }

    private var actionDescription: String {
        switch (card.destination?.isAppStore == true, language) {
        case (true, "ko"): "App Store에서 보기"
        case (true, "ja"): "App Storeで見る"
        case (true, _): "view on the App Store"
        case (false, "ko"): "웹사이트 열기"
        case (false, "ja"): "ウェブサイトを開く"
        case (false, _): "open website"
        }
    }

    private var informationTitle: String {
        switch language {
        case "ko": "광고 정보와 신고"
        case "ja": "広告の詳細と報告"
        default: "Ad information and reporting"
        }
    }
}

private struct PromotionPressStyle: ButtonStyle {
    let pressChanged: (Bool) -> Void
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.65 : 1)
            .onChange(of: configuration.isPressed) { _, pressed in pressChanged(pressed) }
    }
}
#endif
