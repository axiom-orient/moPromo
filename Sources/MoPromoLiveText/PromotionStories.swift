import MoPromo
import MoPromoUI
import SwiftUI

@MainActor
public enum PromotionStories {
    public static func renderer(
        isEnabled: Bool = true,
        story: @escaping (PromotionCard, String) -> PromotionStory?,
        onEvent: @escaping (PromotionCard, PromotionMotionEvent) -> Void = { _, _ in },
        onStage: @escaping (PromotionCard, PromotionStoryStage) -> Void = { _, _ in }
    ) -> PromotionCreativeRenderer {
        PromotionCreativeRenderer(supports: { card, language in
            #if os(iOS)
            story(card, language)?.source == card.description
            #else
            false
            #endif
        }) { context in
            #if os(iOS)
            if let script = story(context.card, context.language),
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
