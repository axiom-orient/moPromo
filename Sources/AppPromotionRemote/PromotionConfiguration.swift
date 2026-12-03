#if !os(Linux)
import Foundation
import AppPromotion

/// Server mode requires a fresh request-bound time proof; it never falls back to the device clock.
public enum PromotionClockPolicy: Equatable, Sendable {
    case device
    case server
}

/// Opt-in to an operator-managed v3/v4 catalog. The operator approves its ads and HTTPS destinations.
public struct PromotionConfiguration: Equatable, Sendable {
    public enum ConfigurationError: Error, Equatable, Sendable { case invalidHost }
    public let endpoint: PromotionEndpoint
    public let host: PromotionAppID
    public let clockPolicy: PromotionClockPolicy

    public init(catalogURL: URL, host: String, clockPolicy: PromotionClockPolicy = .device) throws {
        let id = PromotionAppID(rawValue: host)
        guard id.isValid else { throw ConfigurationError.invalidHost }
        self.endpoint = try PromotionEndpoint(url: catalogURL)
        self.host = id
        self.clockPolicy = clockPolicy
    }
}
#endif
