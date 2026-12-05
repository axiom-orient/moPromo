import Foundation

/// Design budget, not a measured reading-speed or accessibility certification.
/// Reveals and prop assembly are excluded from the fully readable still holds.
public struct PromotionStoryTiming: Hashable, Sendable {
    public let setupReveal: Double = 0.45
    public let setupHold: Double
    public let dustDuration: Double = 0.4
    public let transitionGap: Double = 0.12
    public let payoffSettle: Double = 0.65
    public let payoffHold: Double
    public let exitDuration: Double = 0.18
    public let closingReveal: Double = 0.3
    public let closingHold: Double

    public init(setup: String, payoff: String, closing: String) {
        // Count all Swift Characters, including spaces and punctuation, conservatively.
        setupHold = max(2.4, Double(setup.count) / 8 + 0.5)
        payoffHold = max(2.4, Double(payoff.count) / 8 + 0.5)
        closingHold = max(3, Double(closing.count) / 8 + 0.5)
    }
    public var dustStart: Double { setupReveal + setupHold }
    public var setupEnd: Double { dustStart + dustDuration }
    public var payoffStart: Double { setupEnd + transitionGap }
    public var payoffSettled: Double { payoffStart + payoffSettle }
    public var payoffExit: Double { payoffSettled + payoffHold }
    public var closingStart: Double { payoffExit + exitDuration + transitionGap }
    public var closingSettled: Double { closingStart + closingReveal }
    public var duration: Double { closingSettled + closingHold }
}
