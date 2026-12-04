import MoPromo
import MoPromoUI
import SwiftUI

public enum PromotionMotionPreset: Hashable, Sendable {
    case gather
    case writing
    case speech
}

public enum PromotionMotionEvent: String, Sendable {
    case prepared, started, dustPresented, completed, skipped, failed
}

@MainActor
public enum PromotionLiveText {
    /// Uses the consumer's approved scene choice; no app IDs or ad copy live in the SDK.
    public static func iconRenderer(
        isEnabled: Bool = true,
        preset: @escaping (PromotionCard) -> PromotionMotionPreset?,
        onEvent: @escaping (PromotionCard, PromotionMotionEvent) -> Void = { _, _ in }
    ) -> PromotionIconRenderer {
        PromotionIconRenderer { context in
            #if os(iOS)
            if let choice = preset(context.card) {
                PromotionLiveTextIcon(context: context, preset: choice, isEnabled: isEnabled, onEvent: onEvent)
            } else {
                context.image.resizable().scaledToFit()
            }
            #else
            context.image.resizable().scaledToFit()
            #endif
        }
    }
}
