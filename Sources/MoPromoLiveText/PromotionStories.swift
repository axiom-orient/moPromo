import MoPromo
import MoPromoUI
import SwiftUI

@MainActor
public enum PromotionStories {
    private static func configuredStory(_ card: PromotionCard, _ language: String) -> PromotionStory? {
        guard let creative = card.creative, let copy = creative.localized(language),
              let setup = copy.setup, let payoff = copy.payoff, let motif = creative.motif else { return nil }
        let scene: PromotionStory.Motif
        switch motif {
        case .paperReunion: scene = .paperReunion
        case .pageAssembly: scene = .pageAssembly
        case .speakingUp: scene = .speakingUp
        }
        return PromotionStory(source: card.description, setup: setup, payoff: payoff, closing: copy.closing, motif: scene)
    }

    public static func renderer(
        isEnabled: Bool = true,
        story: @escaping (PromotionCard, String) -> PromotionStory?,
        onEvent: @escaping (PromotionCard, PromotionMotionEvent) -> Void = { _, _ in },
        onStage: @escaping (PromotionCard, PromotionStoryStage) -> Void = { _, _ in }
    ) -> PromotionCreativeRenderer {
        PromotionCreativeRenderer(supports: { card, language in
            #if os(iOS)
            if let creative = card.creative {
                guard creative.localized(language) != nil else { return false }
                return creative.preset != .scene || configuredStory(card, language) != nil
            }
            return story(card, language)?.source == card.description
            #else
            false
            #endif
        }) { context in
            #if os(iOS)
            if let creative = context.card.creative, creative.preset != .scene,
               let copy = creative.localized(context.language) {
                PromotionCaptionPresetView(context: context, copy: copy, preset: creative.preset,
                    isEnabled: isEnabled, onEvent: onEvent, onStage: onStage)
            } else if let script = context.card.creative == nil ? story(context.card, context.language) : configuredStory(context.card, context.language),
               script.source == context.card.description {
                PromotionStoryView(context: context, story: script, isEnabled: isEnabled,
                                   onEvent: onEvent, onStage: onStage)
            }
            #else
            Text(verbatim: context.card.description)
                .font(context.body).foregroundStyle(context.ink)
                .padding(context.contentInsets)
            #endif
        }
    }
}
