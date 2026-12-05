import Foundation

/// Declarative publisher choices, never executable scene code or selection order.
public struct PromotionCreative: Equatable, Sendable, Decodable {
    public enum Preset: String, Codable, Hashable, Sendable { case poster, writing, scene }
    public enum Motif: String, Codable, Hashable, Sendable { case paperReunion, pageAssembly, speakingUp }
    public struct Copy: Equatable, Sendable, Decodable {
        public let setup: String?
        public let payoff: String?
        public let closing: String
    }
    public let preset: Preset
    public let motif: Motif?
    public let copy: [String: Copy]

    public func localized(_ language: String) -> Copy? {
        let code = Locale(identifier: language).language.languageCode?.identifier ?? "en"
        return copy[code]
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        preset = try c.decode(Preset.self, forKey: .preset)
        motif = try c.decodeIfPresent(Motif.self, forKey: .motif)
        copy = try c.decode([String: Copy].self, forKey: .copy)
        func valid(_ value: String, limit: Int) -> Bool {
            !value.isEmpty && value.count <= limit && value == value.trimmingCharacters(in: .whitespacesAndNewlines)
                && !value.contains("<") && !value.contains(">")
                && value.rangeOfCharacter(from: .controlCharacters) == nil
                && !value.unicodeScalars.contains { $0.properties.generalCategory == .format }
        }
        guard !copy.isEmpty, Set(copy.keys).isSubset(of: ["ko", "en", "ja"]),
              preset != .scene || motif != nil,
              copy.values.allSatisfy({ line in
                  valid(line.closing, limit: 24)
                    && (line.setup.map { valid($0, limit: 28) } ?? (preset != .scene))
                    && (line.payoff.map { valid($0, limit: 28) } ?? (preset != .scene))
              }) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Invalid creative"))
        }
    }
    private enum CodingKeys: String, CodingKey { case preset, motif, copy }
}
