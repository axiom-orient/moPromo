import Foundation

/// A bounded, public advertising interaction. It contains no visitor or installation identity.
public struct PromotionEvent: Equatable, Sendable {
    public enum Name: String, Codable, Sendable {
        case adClick = "ad_click"
        case adOpen = "ad_open"
        case adInfo = "ad_info"
    }

    public enum Result: String, Codable, Sendable {
        case requested, accepted, failed, blocked
    }

    /// A finite host-chosen surface key; arbitrary strings cannot add metric buckets.
    public enum Placement: String, Codable, Sendable {
        case home, settings, inline, other
    }

    public enum ValidationError: Error, Equatable, Sendable {
        case invalidCampaign, invalidRevision, invalidHost, invalidTarget, missingRevision, invalidCombination
    }

    public let name: Name
    public let result: Result
    public let campaign: PromotionCampaignID
    public let revision: PromotionCatalogRevision
    public let host: PromotionAppID
    public let target: PromotionAppID
    public let placement: Placement

    /// Derive identity only from the immutable card and catalog revision shown to the person.
    public init(name: Name, result: Result, card: PromotionCard,
                host: PromotionAppID, placement: Placement = .other) throws {
        let hasValidResult: Bool = switch name {
        case .adClick, .adInfo: result == .requested
        case .adOpen: result == .accepted || result == .failed || result == .blocked
        }
        guard hasValidResult else { throw ValidationError.invalidCombination }
        guard host.isValid else { throw ValidationError.invalidHost }
        guard card.target.isValid else { throw ValidationError.invalidTarget }
        do { campaign = try PromotionCampaignID(rawValue: card.id) }
        catch { throw ValidationError.invalidCampaign }
        guard let revision = card.catalogRevision else { throw ValidationError.missingRevision }
        self.revision = revision
        self.name = name
        self.result = result
        self.host = host
        target = card.target
        self.placement = placement
    }
}

/// Public campaign key validated by the same bounded ASCII ID rule as application IDs.
public struct PromotionCampaignID: Equatable, Hashable, Sendable {
    public enum ValidationError: Error, Equatable, Sendable { case invalidCampaign }
    public let rawValue: String

    public init(rawValue: String) throws {
        guard PromotionAppID(rawValue: rawValue).isValid else { throw ValidationError.invalidCampaign }
        self.rawValue = rawValue
    }
}

/// Public catalog revision using the catalog's existing 1–64 lowercase ASCII rule.
public struct PromotionCatalogRevision: Equatable, Hashable, Sendable {
    public enum ValidationError: Error, Equatable, Sendable { case invalidRevision }
    public let rawValue: String

    public init(rawValue: String) throws {
        guard (1...64).contains(rawValue.utf8.count), rawValue.utf8.allSatisfy({
            (97...122).contains($0) || (48...57).contains($0) || $0 == 45
        }) else { throw ValidationError.invalidRevision }
        self.rawValue = rawValue
    }
}
