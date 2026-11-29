import AppPromotion
import Foundation
import Testing

struct ManagedCatalogTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func data(version: Int, count: Int = 1) throws -> Data {
        let asset = String(repeating: "a", count: 64)
        return try JSONSerialization.data(withJSONObject: [
            "schemaVersion": version, "revision": "renewal-01", "enabled": true,
            "validUntil": "2030-01-01T00:00:00Z",
            "campaigns": (0..<count).map { n in [
                "id": "notes-to-target-\(n)", "host": "notes", "target": "target-\(n)",
                "startsAt": "2020-01-01T00:00:00Z", "endsAt": "2030-01-01T00:00:00Z",
                "title": ["ko": "그림", "en": "Drawing", "ja": "描く"],
                "description": ["ko": "아이디어를 남겨요.", "en": "Save an idea.", "ja": "アイデアを残す。"],
                "destination": "https://example.com/draw", "layout": "visual",
                "artwork": ["path": "/v4/assets/\(asset).jpg", "sha256": asset]
            ] }
        ])
    }

    @Test func modernCatalogKeepsLegacyLimitsAndTrustSeparate() throws {
        let host = PromotionAppID(rawValue: "notes")
        let modern = try PromotionCatalog(data: data(version: 4, count: 128))
        #expect(modern.rotation(host: host, language: "en").card(at: now) != nil)
        #expect(modern.rotation(host: host, targets: [], language: "en").card(at: now) == nil)
        #expect(throws: PromotionCatalog.ReadError.campaignLimit) {
            try PromotionCatalog(data: data(version: 4, count: 129))
        }
        #expect(throws: PromotionCatalog.ReadError.campaignLimit) {
            try PromotionCatalog(data: data(version: 3, count: 13))
        }
    }

    @Test func modernCreativeAndJapaneseDoNotChangeLegacyPresentation() throws {
        let host = PromotionAppID(rawValue: "notes")
        let modern = try #require(try PromotionCatalog(data: data(version: 4))
            .rotation(host: host, language: "ja-JP").card(at: now))
        #expect(modern.title == "描く")
        #expect(modern.description == "アイデアを残す。")
        #expect(modern.layout == .visual)
        #expect(modern.artwork != nil)
        let legacy = try #require(try PromotionCatalog(data: data(version: 3))
            .rotation(host: host, language: "ja-JP").card(at: now))
        #expect(legacy.title == "Drawing")
        #expect(legacy.layout == .compact)
        #expect(legacy.artwork == nil)
        #expect(legacy.destinationURL == modern.destinationURL)
    }

    @Test func artworkCannotEscapeApprovedContentAddressedPaths() throws {
        let hash = String(repeating: "a", count: 64)
        #expect(throws: PromotionAsset.ReferenceError.self) {
            try PromotionAsset(path: "https://example.com/\(hash).png", sha256: hash)
        }
        #expect(throws: PromotionAsset.ReferenceError.self) {
            try PromotionAsset(path: "/v4/assets/../\(hash).png", sha256: hash)
        }
        #expect(try PromotionAsset(path: "/v2/assets/\(hash).png", sha256: hash).sha256 == hash)
    }
}
