import Foundation
import MoPromo
import Testing

struct PromotionEventTests {
    private let host = PromotionAppID(rawValue: "notes")

    @Test func eventPreservesDisplayedPublicIdentityAndBoundedPlacement() throws {
        let card = try card(id: "notes-to-sketch")
        let event = try PromotionEvent(name: .adClick, result: .requested, card: card,
                                       host: host, placement: .inline)

        #expect(event.campaign.rawValue == "notes-to-sketch")
        #expect(event.revision.rawValue == "catalog-01")
        #expect(event.host == host)
        #expect(event.target == card.target)
        #expect(event.placement == .inline)
    }

    @Test func catalogRotationsAttachRevisionToBothTrustModes() throws {
        let date = Date(timeIntervalSince1970: 1_893_456_000)
        let remote = try #require(catalog(version: 3).rotation(host: host, language: "en").card(at: date))
        let destination = try PromotionDestination(url: #require(URL(string: "https://example.com/offer")))
        let local = try PromotionTarget(id: .init(rawValue: "sketch"), title: "Sketch", destination: destination)
        let approved = try #require(catalog(version: 2).rotation(host: host, targets: [local], language: "en").card(at: date))
        #expect(remote.catalogRevision?.rawValue == "catalog-01")
        #expect(approved.catalogRevision == remote.catalogRevision)
    }

    @Test func eventRejectsFreeFormIdentityAndRevisionValues() throws {
        #expect(throws: PromotionCampaignID.ValidationError.invalidCampaign) {
            try PromotionCampaignID(rawValue: "notes to sketch")
        }
        let manualCard = PromotionCard(id: "notes-to-sketch", target: .init(rawValue: "sketch"),
                                       title: "Sketch", description: "Draw an idea.", destination: nil)
        #expect(throws: PromotionEvent.ValidationError.missingRevision) {
            try PromotionEvent(name: .adClick, result: .requested, card: manualCard, host: host)
        }
        #expect(throws: PromotionCatalogRevision.ValidationError.invalidRevision) {
            try PromotionCatalogRevision(rawValue: "Catalog-01")
        }
        #expect(throws: PromotionCatalogRevision.ValidationError.invalidRevision) {
            try PromotionCatalogRevision(rawValue: String(repeating: "a", count: 65))
        }
        #expect(try PromotionCatalogRevision(rawValue: "catalog-01").rawValue == "catalog-01")
    }

    @Test func eventRejectsInvalidNameResultCombinations() throws {
        let card = try card(id: "notes-to-sketch")
        #expect(throws: PromotionEvent.ValidationError.invalidCombination) {
            try PromotionEvent(name: .adClick, result: .accepted, card: card, host: host)
        }
        #expect(throws: PromotionEvent.ValidationError.invalidCombination) {
            try PromotionEvent(name: .adOpen, result: .requested, card: card, host: host)
        }
        #expect(throws: PromotionEvent.ValidationError.invalidCombination) {
            try PromotionEvent(name: .adInfo, result: .failed, card: card, host: host)
        }
    }

    @Test func catalogKeepsItsExistingRevisionFailureContract() throws {
        let data = try JSONSerialization.data(withJSONObject: [
            "schemaVersion": 3, "revision": "Catalog-01", "enabled": true,
            "validUntil": "2030-01-01T00:00:00Z", "campaigns": [] as [[String: String]]
        ])
        #expect(throws: PromotionCatalog.ReadError.invalidRevision) {
            try PromotionCatalog(data: data)
        }
    }

    private func card(id: String) throws -> PromotionCard {
        let destination = try PromotionDestination(url: #require(URL(string: "https://example.com/offer")))
        return PromotionCard(id: id, target: .init(rawValue: "sketch"), title: "Sketch", description: "Draw an idea.",
                             destination: destination,
                             catalogRevision: try PromotionCatalogRevision(rawValue: "catalog-01"))
    }

    private func catalog(version: Int) throws -> PromotionCatalog {
        let campaign: [String: Any] = [
            "id": "notes-to-sketch", "host": "notes", "target": "sketch",
            "startsAt": "2030-01-01T00:00:00Z", "endsAt": "2030-01-02T00:00:00Z",
            "title": ["ko": "그림 앱", "en": "Sketch"],
            "description": ["ko": "아이디어를 남겨요.", "en": "Draw an idea."],
            "destination": "https://example.com/offer"
        ]
        let data = try JSONSerialization.data(withJSONObject: [
            "schemaVersion": version, "revision": "catalog-01", "enabled": true,
            "validUntil": "2030-01-03T00:00:00Z", "campaigns": [campaign]
        ])
        return try PromotionCatalog(data: data)
    }
}
