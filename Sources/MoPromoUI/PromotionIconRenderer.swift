#if canImport(SwiftUI)
import MoPromo
import SwiftUI

/// Presentation only: a renderer cannot replace the selected card's actions.
@MainActor
public struct PromotionIconRenderer {
    public struct Context {
        public let card: PromotionCard
        public let image: Image
        public let size: CGFloat
        public let ink: Color
        public let isPressed: Bool
        private let failure: (any Error) -> Void

        init(card: PromotionCard, image: Image, size: CGFloat, ink: Color,
             isPressed: Bool, failure: @escaping (any Error) -> Void) {
            self.card = card; self.image = image; self.size = size; self.ink = ink
            self.isPressed = isPressed; self.failure = failure
        }

        public func reportFailure(_ error: any Error) { failure(error) }
    }

    private let render: (Context) -> AnyView

    public init<Content: View>(@ViewBuilder content: @escaping (Context) -> Content) {
        render = { AnyView(content($0)) }
    }

    func view(_ context: Context) -> some View { render(context) }
}

public enum PromotionLayoutPolicy: Hashable, Sendable {
    case catalog
    case compact
}
#endif
