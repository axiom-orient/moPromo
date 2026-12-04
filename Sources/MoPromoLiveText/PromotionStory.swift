import Foundation
import MoPromo
import MoPromoUI
import SwiftUI

public struct PromotionStory: Hashable, Sendable {
    public enum Motif: Hashable, Sendable {
        case paperReunion, pageAssembly, speakingUp
    }

    public let source: String
    public let setup: String
    public let payoff: String
    public let motif: Motif

    public init?(copy: String, breakAfter separator: String = ". ", motif: Motif) {
        guard !separator.isEmpty, separator.utf8.count <= 16, copy.count <= 56,
              !copy.contains(where: { $0.isNewline }),
              let boundary = copy.range(of: separator) else { return nil }
        let setup = String(copy[..<boundary.upperBound]).trimmingCharacters(in: .whitespaces)
        let payoff = String(copy[boundary.upperBound...]).trimmingCharacters(in: .whitespaces)
        guard !setup.isEmpty, !payoff.isEmpty, setup.count <= 28, payoff.count <= 28 else { return nil }
        source = copy; self.setup = setup; self.payoff = payoff; self.motif = motif
    }
}

public enum PromotionStoryStage: String, Sendable {
    case setup, payoff, resolution, complete, still
}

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
