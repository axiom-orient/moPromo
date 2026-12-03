#if !os(Linux)
import AppPromotion
@testable import AppPromotionRemote
import Foundation
import Testing

struct ServerTimeTests {
    private let origin = Date(timeIntervalSince1970: 1_893_456_000)
    private let nonce = "aaaaaaaa-0000-0000-0000-000000000001"
    private let host = PromotionAppID(rawValue: "notes")

    @Test func serverWindowSurvivesWrongDeviceDatesAndExpiresWithoutWallTime() throws {
        let clock = ContinuousClock.now, received = clock.advanced(by: .milliseconds(100))
        let proof = try timing(start: clock, received: received)
        let catalog = try catalog(start: 10, end: 100)
        let feed = PromotionFeed(catalog: catalog, serverTime: proof)
        // A fast device would expose this future campaign with the legacy API.
        #expect(catalog.rotation(host: host, language: "en").card(at: origin.addingTimeInterval(50)) != nil)
        #expect(feed.serverCard(host: host, language: "en", at: received) == nil)
        #expect(feed.serverCard(host: host, language: "en", at: received.advanced(by: .seconds(11))) != nil)
        let card = try #require(feed.serverCard(host: host, language: "en", at: received.advanced(by: .seconds(20))))
        #expect(!feed.permitsServerCard(card, host: host, language: "en", at: clock.advanced(by: .seconds(60))))
        #expect(feed.serverCard(host: host, language: "en", at: received.advanced(by: .seconds(3_600))) == nil)
        #expect(feed.serverUpdateDelay(host: host, language: "en", at: received) == 11)
        #expect(proof.window(at: clock) == nil)
    }

    @Test func deadlineIsExclusiveAndUncertaintyDoesNotAuthorizeAcrossIt() throws {
        let clock = ContinuousClock.now, received = clock.advanced(by: .milliseconds(100))
        let feed = PromotionFeed(catalog: try catalog(start: 0, end: 30), serverTime: try timing(start: clock, received: received))
        #expect(feed.serverCard(host: host, language: "en", at: received) == nil)
        let card = try #require(feed.serverCard(host: host, language: "en", at: received.advanced(by: .seconds(2))))
        #expect(feed.serverCard(host: host, language: "en", at: received.advanced(by: .seconds(28))) != nil)
        #expect(feed.serverCard(host: host, language: "en", at: received.advanced(by: .seconds(29.9))) == nil)
        #expect(!feed.permitsServerCard(card, host: host, language: "en", at: received.advanced(by: .seconds(30))))
        #expect(try catalog(start: 0, end: 30).rotation(host: host, language: "en").card(at: Date(timeIntervalSince1970: .nan)) == nil)
    }

    @Test func proofRejectsCacheReplayWrongNonceMissingTimeAndExcessiveLease() throws {
        let clock = ContinuousClock.now, received = clock.advanced(by: .milliseconds(100))
        for change in [
            ["Age": "1"], ["Age": "invalid"], ["X-AppPromotion-Request": "different-request"],
            ["X-AppPromotion-Time": ""], ["X-AppPromotion-Time": "NaN"],
            ["X-AppPromotion-Lease-Seconds": "0"], ["X-AppPromotion-Lease-Seconds": "301"],
            ["Cache-Control": "public, max-age=300"]
        ] {
            #expect(throws: (any Error).self) { try timing(start: clock, received: received, changes: change) }
        }
        #expect(throws: PromotionTimeError.expiredFeed) {
            try timing(start: clock, received: clock.advanced(by: .seconds(60)))
        }
    }

    @Test func pressedCreativeCanOutliveRotationButNotItsApproval() throws {
        let clock = ContinuousClock.now, received = clock.advanced(by: .milliseconds(100))
        let feed = PromotionFeed(catalog: try catalog(start: 0, end: 200, second: true),
                                 serverTime: try timing(start: clock, received: received,
                                     changes: ["X-AppPromotion-Lease-Seconds": "180"]))
        let card = try #require(feed.serverCard(host: host, language: "en", at: received.advanced(by: .seconds(2))))
        #expect(feed.serverCard(host: host, language: "en", at: received.advanced(by: .seconds(62)))?.id != card.id)
        #expect(feed.permitsServerCard(card, host: host, language: "en", at: received.advanced(by: .seconds(62))))
        let stopped = PromotionFeed(catalog: try catalog(start: 0, end: 200, enabled: false),
                                   serverTime: try timing(start: clock, received: received))
        #expect(!stopped.permitsServerCard(card, host: host, language: "en", at: received))
    }

    @Test func explicitPolicyKeepsLegacyCallersCompatible() throws {
        let url = try #require(URL(string: "https://example.com/v4/campaigns.json"))
        #expect(try PromotionConfiguration(catalogURL: url, host: "notes").clockPolicy == .device)
        #expect(try PromotionConfiguration(catalogURL: url, host: "notes", clockPolicy: .server).clockPolicy == .server)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["APP_PROMOTION_SERVER_PROOF"] != nil))
    func actualLocalWorkerHeadersAndCatalogSatisfyTheSDKContract() throws {
        let path = try #require(ProcessInfo.processInfo.environment["APP_PROMOTION_SERVER_PROOF"])
        let fixture = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: path))) as? [String: Any])
        let source = try #require(fixture["sourceURL"] as? String)
        #expect(source.hasPrefix("http://127.0.0.1:")) // Isolated workerd contract, not production TLS qualification.
        let headers = try #require(fixture["headers"] as? [String: String])
        let expectedNonce = try #require(fixture["nonce"] as? String)
        let body = try #require((fixture["catalog"] as? String)?.data(using: .utf8))
        let response = try #require(HTTPURLResponse(url: URL(string: source)!, statusCode: 200,
            httpVersion: "HTTP/1.1", headerFields: headers))
        let started = ContinuousClock.now, received = started.advanced(by: .milliseconds(10))
        let proof = try PromotionServerTime(response: response, nonce: expectedNonce, startedAt: started, receivedAt: received)
        let catalogJSON = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let hostID = try #require((catalogJSON["campaigns"] as? [[String: Any]])?.first?["host"] as? String)
        let feed = PromotionFeed(catalog: try PromotionCatalog(data: body), serverTime: proof)
        #expect(feed.serverCard(host: .init(rawValue: hostID), language: "en", at: received) != nil)
        #expect(feed.serverCard(host: .init(rawValue: hostID), language: "en", at: started.advanced(by: .seconds(60))) == nil)
    }

    private func timing(start: ContinuousClock.Instant, received: ContinuousClock.Instant,
                        changes: [String: String] = [:]) throws -> PromotionServerTime {
        var headers = ["X-AppPromotion-Time": "1893456000000", "X-AppPromotion-Request": nonce,
                       "X-AppPromotion-Lease-Seconds": "60", "Cache-Control": "no-store"]
        headers.merge(changes) { _, new in new }
        let response = try #require(HTTPURLResponse(url: URL(string: "https://example.com/v4/campaigns.json")!,
                                                  statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers))
        return try PromotionServerTime(response: response, nonce: nonce, startedAt: start, receivedAt: received)
    }

    private func catalog(start: TimeInterval, end: TimeInterval, second: Bool = false, enabled: Bool = true) throws -> PromotionCatalog {
        let formatter = ISO8601DateFormatter()
        func campaign(_ id: String) -> [String: Any] {
            ["id": id, "host": host.rawValue, "target": id,
             "startsAt": formatter.string(from: origin.addingTimeInterval(start)),
             "endsAt": formatter.string(from: origin.addingTimeInterval(end)),
             "title": ["ko": "파트너", "en": "Partner"], "description": ["ko": "소개", "en": "Description"],
             "destination": "https://example.com/" + id]
        }
        let data = try JSONSerialization.data(withJSONObject: ["schemaVersion": 4, "revision": "clock-test",
            "enabled": enabled, "validUntil": formatter.string(from: origin.addingTimeInterval(600)),
            "campaigns": second ? [campaign("partner"), campaign("other")] : [campaign("partner")]])
        return try PromotionCatalog(data: data)
    }
}
#endif
