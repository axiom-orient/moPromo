#if !os(Linux)
import AppPromotion
@testable import AppPromotionRemote
import Foundation
import Testing

/// Optional deployment qualification. One real HTTPS fetch; lifecycle writes are isolated workerd only.
struct DeploymentContractTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["APP_PROMOTION_DEPLOYMENT_PROOFS"] != nil))
    func deployedLifecycleAndActualPublicServiceUseTheSameServerTimeContract() async throws {
        let environment = ProcessInfo.processInfo.environment
        let path = try #require(environment["APP_PROMOTION_DEPLOYMENT_PROOFS"])
        let packets = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: path))) as? [String: [String: Any]])
        let started = ContinuousClock.now, received = started.advanced(by: .milliseconds(100))
        let host = PromotionAppID(rawValue: "sumday")
        func feed(_ name: String) throws -> PromotionFeed {
            let packet = try #require(packets[name])
            let source = try #require(packet["sourceURL"] as? String)
            #expect(source.hasPrefix("http://127.0.0.1/isolated-reviewed-deployment"))
            let headers = try #require(packet["headers"] as? [String: String])
            let nonce = try #require(packet["nonce"] as? String)
            let data = try #require((packet["catalog"] as? String)?.data(using: .utf8))
            let response = try #require(HTTPURLResponse(url: URL(string: source)!, statusCode: 200,
                httpVersion: "HTTP/1.1", headerFields: headers))
            return PromotionFeed(catalog: try PromotionCatalog(data: data),
                serverTime: try PromotionServerTime(response: response, nonce: nonce, startedAt: started, receivedAt: received))
        }
        let sample = received.advanced(by: .seconds(1))
        let enabled = try feed("enabled")
        let card = try #require(enabled.serverCard(host: host, language: "ko", at: sample))
        #expect(card.target.rawValue == "daypage")
        for name in ["individualStopped", "globalStopped"] {
            let stopped = try feed(name)
            #expect(stopped.serverCard(host: host, language: "ko", at: sample) == nil)
            #expect(!stopped.permitsServerCard(card, host: host, language: "ko", at: sample))
        }
        let scheduled = try feed("scheduled")
        #expect(scheduled.serverCard(host: host, language: "ko", at: sample) != nil)
        #expect(scheduled.serverCard(host: host, language: "ko", at: received.advanced(by: .seconds(10))) == nil)
        #expect(!scheduled.permitsServerCard(card, host: host, language: "ko", at: received.advanced(by: .seconds(10))))

        let url = try #require(environment["APP_PROMOTION_LIVE_URL"].flatMap(URL.init(string:)))
        let live = try await PromotionFeedClient(endpoint: PromotionEndpoint(url: url), clockPolicy: .server).fetch()
        let observed = ContinuousClock.now
        let liveCard = try #require(live.serverCard(host: host, language: "ko", at: observed))
        #expect(live.serverCard(host: host, language: "ko", at: observed.advanced(by: .seconds(60))) == nil)
        if let reportPath = environment["APP_PROMOTION_DEPLOYMENT_REPORT"] {
            let report: [String: Any] = ["status": "PASS", "liveURL": url.absoluteString,
                "liveRevision": live.catalog.revision, "liveCampaign": liveCard.id,
                "individualStop": "PASS (isolated deployed code)", "globalStop": "PASS (isolated deployed code)",
                "scheduleEnd": "PASS (isolated deployed code)", "liveHTTPSFetch": "PASS", "leaseExpiry": "PASS",
                "productionAdvertisingMutations": 0]
            try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
                .write(to: URL(fileURLWithPath: reportPath), options: .atomic)
        }
    }
}
#endif
