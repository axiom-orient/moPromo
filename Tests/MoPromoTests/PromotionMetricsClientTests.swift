#if !os(Linux)
import Foundation
import MoPromo
@testable import MoPromoRemote
import Testing

struct PromotionMetricsClientTests {
    @Test func consentFalseDoesNotSendAndReportsAdmissionBlock() async throws {
        let endpoint = try PromotionEndpoint(url: #require(URL(string: "https://metrics.example.com/v1/events")))
        let client = PromotionMetricsClient(endpoint: endpoint)
        let result = await client.record(try event(), consent: false)
        if case .failure(.consentNotGranted) = result { #expect(true) }
        else { #expect(Bool(false)) }
    }

    @Test func wireContainsOnlyTheVersionedStaticDimensions() throws {
        let body = try PromotionMetricsClient.requestBody(event: event(), environment: .debug)
        let json = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(Set(json.keys) == Set([
            "schemaVersion", "name", "result", "campaign", "revision", "host", "target", "placement", "environment"
        ]))
        #expect(json["schemaVersion"] as? Int == 1)
        #expect(json["name"] as? String == "ad_open")
        #expect(json["result"] as? String == "accepted")
        #expect(json["campaign"] as? String == "notes-to-sketch")
        #expect(json["revision"] as? String == "catalog-01")
        #expect(json["host"] as? String == "notes")
        #expect(json["target"] as? String == "sketch")
        #expect(json["placement"] as? String == "home")
        #expect(json["environment"] as? String == "debug")
    }

    @Test func collectorRequiresBoundedAccepted202Receipt() throws {
        let accepted = PromotionMetricsClient.validateResponse(
            statusCode: 202, contentType: "application/json", body: Data(#"{"accepted":true}"#.utf8))
        if case .success = accepted { #expect(true) } else { #expect(Bool(false)) }

        #expect(failure(PromotionMetricsClient.validateResponse(
            statusCode: 200, contentType: "application/json", body: Data(#"{"accepted":true}"#.utf8))
        ) == .httpStatus(200))
        #expect(failure(PromotionMetricsClient.validateResponse(
            statusCode: 202, contentType: "application/json", body: Data(#"{"accepted":false}"#.utf8))
        ) == .notAccepted)
        #expect(failure(PromotionMetricsClient.validateResponse(
            statusCode: 202, contentType: "application/json", body: Data("not-json".utf8))
        ) == .malformedResponse)
        #expect(failure(PromotionMetricsClient.validateResponse(
            statusCode: 202, contentType: "application/json", body: Data(repeating: 32, count: PromotionMetricsClient.maximumResponseBytes + 1))
        ) == .responseTooLarge)
    }

    private func event() throws -> PromotionEvent {
        let destination = try PromotionDestination(url: #require(URL(string: "https://example.com/offer")))
        let card = PromotionCard(id: "notes-to-sketch", target: .init(rawValue: "sketch"), title: "Sketch",
                                 description: "Draw an idea.", destination: destination,
                                 catalogRevision: try PromotionCatalogRevision(rawValue: "catalog-01"))
        return try PromotionEvent(name: .adOpen, result: .accepted, card: card,
                                  host: .init(rawValue: "notes"), placement: .home)
    }

    private func failure(_ result: Result<Void, PromotionMetricsError>) -> PromotionMetricsError? {
        if case let .failure(error) = result { error } else { nil }
    }
}
#endif
