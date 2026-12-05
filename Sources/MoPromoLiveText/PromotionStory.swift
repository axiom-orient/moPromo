import Foundation

public struct PromotionStory: Hashable, Sendable {
    public enum Motif: Hashable, Sendable {
        case paperReunion, pageAssembly, speakingUp
    }

    public let source: String
    public let setup: String
    public let payoff: String
    public let closing: String
    public let motif: Motif
    public var timing: PromotionStoryTiming { .init(setup: setup, payoff: payoff, closing: closing) }

    public init?(copy: String, breakAfter separator: String = ". ", motif: Motif) {
        guard !separator.isEmpty, separator.utf8.count <= 16, copy.count <= 56,
              !copy.contains(where: { $0.isNewline }),
              let boundary = copy.range(of: separator) else { return nil }
        let setup = String(copy[..<boundary.upperBound]).trimmingCharacters(in: .whitespaces)
        let payoff = String(copy[boundary.upperBound...]).trimmingCharacters(in: .whitespaces)
        guard !setup.isEmpty, !payoff.isEmpty, setup.count <= 28, payoff.count <= 28 else { return nil }
        source = copy; self.setup = setup; self.payoff = payoff; closing = copy; self.motif = motif
    }
    /// Authored copy for each role, bound to the exact approved catalog description.
    /// The closing is an independent line, never the scene transcript repeated.
    public init?(source: String, setup: String, payoff: String, closing: String, motif: Motif) {
        func valid(_ text: String, limit: Int) -> Bool {
            !text.isEmpty && text.count <= limit && text.trimmingCharacters(in: .whitespacesAndNewlines) == text &&
            !text.unicodeScalars.contains { CharacterSet.controlCharacters.contains($0) || $0.properties.generalCategory == .format }
        }
        func words(_ text: String) -> String {
            String(String.UnicodeScalarView(text.precomposedStringWithCanonicalMapping.unicodeScalars.filter {
                CharacterSet.alphanumerics.contains($0)
            })).lowercased()
        }
        guard valid(source, limit: 60), valid(setup, limit: 28), valid(payoff, limit: 28),
              valid(closing, limit: 24), !words(closing).isEmpty,
              ![source, setup, payoff].contains(where: { words($0) == words(closing) }) else { return nil }
        self.source = source; self.setup = setup; self.payoff = payoff
        self.closing = closing; self.motif = motif
    }
}

public enum PromotionStoryStage: String, Sendable {
    case setup, setupExit, payoff, payoffExit, resolution, complete, still
}

