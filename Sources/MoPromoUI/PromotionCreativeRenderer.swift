#if canImport(SwiftUI)
import MoPromo
import SwiftUI

@MainActor
public struct PromotionCreativeRenderer {
    public struct Context {
        public let card: PromotionCard
        public let language: String
        public let icon: Image?
        public let artwork: Image?
        public let ink: Color
        public let secondaryInk: Color
        public let surface: Color
        public let rule: Color
        public let accent: Color
        public let title: Font
        public let body: Font
        public let caption: Font
        public let contentInsets: EdgeInsets
        public let isPressed: Bool
        private let failure: (any Error) -> Void

        init(card: PromotionCard, language: String, icon: Image?, artwork: Image?, style: PromotionCardView.Style,
             isPressed: Bool, failure: @escaping (any Error) -> Void) {
            self.card = card; self.language = language; self.icon = icon; self.artwork = artwork
            ink = style.ink; secondaryInk = style.secondaryInk; surface = style.surface
            rule = style.rule; accent = style.accent; title = style.title; body = style.body; caption = style.caption
            contentInsets = EdgeInsets(top: style.inset * 0.5 + 20, leading: style.inset,
                                       bottom: style.inset * 0.5, trailing: 48)
            self.isPressed = isPressed; self.failure = failure
        }

        public func reportFailure(_ error: any Error) { failure(error) }
    }

    private let accepts: (PromotionCard, String) -> Bool
    private let render: (Context) -> AnyView

    public init<Content: View>(
        supports: @escaping (PromotionCard, String) -> Bool,
        @ViewBuilder content: @escaping (Context) -> Content
    ) {
        accepts = supports
        render = { AnyView(content($0)) }
    }

    func supports(_ card: PromotionCard, language: String) -> Bool { accepts(card, language) }
    func view(_ context: Context) -> some View { render(context) }
}
#endif
