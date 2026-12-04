import LiveTextApple

/// Two original decorative glyphs, rendered by LiveText's semantic-stroke engine.
struct PromotionAccentFace: InlineWritingFace {
    let id = "mopromo.decorative-accent"
    let version = "1"

    func glyph(for character: Character) throws -> InlineWritingGlyph? {
        let paths: [[(Double, Double)]]
        switch character {
        case "?":
            paths = [[(0.20, 0.25), (0.22, 0.15), (0.33, 0.10), (0.56, 0.10),
                      (0.70, 0.20), (0.72, 0.33), (0.65, 0.43), (0.48, 0.53), (0.46, 0.67)],
                     [(0.46, 0.87)]]
        case "!":
            paths = [[(0.44, 0.12), (0.43, 0.40), (0.42, 0.66)], [(0.42, 0.87)]]
        default:
            return nil
        }
        return try InlineWritingGlyph(character: String(character), advance: 0.9,
            strokes: paths.map { points in
                try InlineWritingStroke(points: points.map { try InlineNormalizedWritingPoint(x: $0.0, y: $0.1) })
            })
    }
}
