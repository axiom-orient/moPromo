import Foundation

/// Immutable catalog. Selection owns dates; adapters own retrieval and freshness.
public struct PromotionCatalog: Sendable {
    public enum ReadError: Error, Equatable, Sendable {
        case sizeLimit, malformed, unsupportedSchema, invalidRevision, campaignLimit, duplicateCampaignID
    }

    public let revision: String
    public let validUntil: Date
    public let schemaVersion: Int
    private let enabled: Bool
    private let catalogRevision: PromotionCatalogRevision
    private let campaigns: [Campaign]

    public init(data: Data) throws {
        guard data.count <= 128 * 1024 else { throw ReadError.sizeLimit }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload: Payload
        do { payload = try decoder.decode(Payload.self, from: data) }
        catch { throw ReadError.malformed }
        guard [2, 3, 4].contains(payload.schemaVersion) else { throw ReadError.unsupportedSchema }
        guard data.count <= (payload.schemaVersion == 4 ? 128 : 32) * 1024 else { throw ReadError.sizeLimit }
        let catalogRevision: PromotionCatalogRevision
        do { catalogRevision = try PromotionCatalogRevision(rawValue: payload.revision) }
        catch { throw ReadError.invalidRevision }
        guard payload.campaigns.count <= (payload.schemaVersion == 4 ? 128 : 12) else { throw ReadError.campaignLimit }
        guard Set(payload.campaigns.map(\.id)).count == payload.campaigns.count else {
            throw ReadError.duplicateCampaignID
        }
        guard payload.schemaVersion != 4 || !payload.campaigns.contains(where: \.invalidCreative) else { throw ReadError.malformed }
        revision = catalogRevision.rawValue; self.catalogRevision = catalogRevision
        enabled = payload.enabled; validUntil = payload.validUntil
        schemaVersion = payload.schemaVersion
        campaigns = payload.campaigns.filter {
            (try? PromotionCampaignID(rawValue: $0.id)) != nil
                && PromotionAppID.valid($0.host) && PromotionAppID.valid($0.target)
                && $0.startsAt < $0.endsAt && Self.validCopy($0.description.ko) && Self.validCopy($0.description.en)
        }
    }

    /// Local registry fixes names and destinations; only campaign content comes from the catalog.
    public func rotation(host: PromotionAppID, targets: [PromotionTarget], language: String,
                         notAfter: Date? = nil, notBefore: Date? = nil) -> PromotionRotation {
        let uniqueRegistry = Set(targets.map(\.id)).count == targets.count
        let entries = campaigns.compactMap { campaign -> PromotionRotation.Entry? in
            guard campaign.host == host.rawValue, campaign.target != host.rawValue,
                  let target = targets.first(where: { $0.id.rawValue == campaign.target }) else { return nil }
            return .init(card: PromotionCard(id: campaign.id, target: target.id, title: target.title,
                description: campaign.description.text(language: language),
                destination: target.destination, icon: campaign.icon, catalogRevision: catalogRevision),
                startsAt: campaign.startsAt, endsAt: campaign.endsAt)
        }
        return makeRotation(host: host, permitted: schemaVersion == 2 && uniqueRegistry,
                            entries: entries, notAfter: notAfter, notBefore: notBefore)
    }

    /// Explicitly trust the selected v3 catalog operator to approve titles and destinations.
    /// This path never falls back to the v2 local registry.
    public func rotation(host: PromotionAppID, language: String,
                         notAfter: Date? = nil, notBefore: Date? = nil) -> PromotionRotation {
        let entries = campaigns.compactMap { campaign -> PromotionRotation.Entry? in
            guard campaign.host == host.rawValue, campaign.target != host.rawValue,
                  let title = campaign.title, Self.validCopy(title.ko), Self.validCopy(title.en),
                  let raw = campaign.destination, let url = URL(string: raw),
                  let destination = try? PromotionDestination(url: url) else { return nil }
            return .init(card: PromotionCard(id: campaign.id, target: .init(rawValue: campaign.target),
                title: title.text(language: language, extended: schemaVersion == 4),
                description: campaign.description.text(language: language, extended: schemaVersion == 4),
                destination: destination, icon: campaign.icon,
                artwork: schemaVersion == 4 ? campaign.artwork : nil,
                layout: schemaVersion == 4 ? campaign.layout : .compact,
                catalogRevision: catalogRevision,
                creative: schemaVersion == 4 ? campaign.creative : nil),
                startsAt: campaign.startsAt, endsAt: campaign.endsAt)
        }
        return makeRotation(host: host, permitted: schemaVersion == 3 || schemaVersion == 4, entries: entries,
                            notAfter: notAfter, notBefore: notBefore)
    }

    private func makeRotation(host: PromotionAppID, permitted: Bool, entries: [PromotionRotation.Entry],
                              notAfter: Date?, notBefore: Date?) -> PromotionRotation {
        let validBounds = (notAfter?.timeIntervalSince1970.isFinite ?? true)
            && (notBefore?.timeIntervalSince1970.isFinite ?? true)
        return PromotionRotation(enabled: enabled && permitted && validBounds && PromotionAppID.valid(host.rawValue),
            validFrom: notBefore, validUntil: min(validUntil, notAfter ?? validUntil), entries: entries)
    }

    private static func validCopy(_ value: String) -> Bool {
        !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && value.count <= 60
            && !value.contains("<") && !value.contains(">")
            && value.rangeOfCharacter(from: CharacterSet.controlCharacters.union(.newlines)) == nil
            && !value.unicodeScalars.contains { $0.properties.generalCategory == .format }
    }

    private struct Payload: Decodable {
        let schemaVersion: Int
        let revision: String
        let enabled: Bool
        let validUntil: Date
        let campaigns: [Campaign]
    }

    private struct Campaign: Decodable, Sendable {
        struct Copy: Decodable, Sendable {
            let ko: String; let en: String; let ja: String?
            private enum CodingKeys: String, CodingKey { case ko, en, ja }
            init(from decoder: any Decoder) throws {
                let values = try decoder.container(keyedBy: CodingKeys.self)
                ko = try values.decode(String.self, forKey: .ko)
                en = try values.decode(String.self, forKey: .en)
                ja = try? values.decodeIfPresent(String.self, forKey: .ja)
            }
            func text(language: String, extended: Bool = false) -> String {
                let code = Locale(identifier: language).language.languageCode?.identifier
                if code == "ko" { return ko }
                if extended, code == "ja", let ja, PromotionCatalog.validCopy(ja) { return ja }
                return en
            }
        }
        let id: String
        let host: String
        let target: String
        let startsAt: Date
        let endsAt: Date
        let description: Copy
        let icon: PromotionAsset?
        let title: Copy?
        let destination: String?
        let artwork: PromotionAsset?
        let layout: PromotionLayout
        let creative: PromotionCreative?
        let invalidCreative: Bool

        private enum CodingKeys: String, CodingKey {
            case id, host, target, startsAt, endsAt, description, icon, title, destination, artwork, layout, creative
        }

        init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            id = try values.decode(String.self, forKey: .id)
            host = try values.decode(String.self, forKey: .host)
            target = try values.decode(String.self, forKey: .target)
            startsAt = try values.decode(Date.self, forKey: .startsAt)
            endsAt = try values.decode(Date.self, forKey: .endsAt)
            description = try values.decode(Copy.self, forKey: .description)
            // A bad optional image reference must not remove a valid text advertisement.
            icon = try? values.decodeIfPresent(PromotionAsset.self, forKey: .icon)
            title = try? values.decodeIfPresent(Copy.self, forKey: .title)
            destination = try? values.decodeIfPresent(String.self, forKey: .destination)
            artwork = try? values.decodeIfPresent(PromotionAsset.self, forKey: .artwork)
            layout = (try? values.decode(PromotionLayout.self, forKey: .layout)) ?? .compact
            do { creative = try values.decodeIfPresent(PromotionCreative.self, forKey: .creative); invalidCreative = false }
            catch { creative = nil; invalidCreative = true }
        }
    }
}

public struct PromotionRotation: Sendable {
    fileprivate struct Entry: Sendable {
        let card: PromotionCard
        let startsAt: Date
        let endsAt: Date
    }
    fileprivate let enabled: Bool
    fileprivate let validFrom: Date?
    fileprivate let validUntil: Date
    fileprivate let entries: [Entry]

    public func card(at date: Date) -> PromotionCard? {
        guard date.timeIntervalSince1970.isFinite else { return nil }
        return card(validThroughout: date...date)
    }

    /// A remote clock is an interval, not a claim of zero network uncertainty.
    public func card(validThroughout interval: ClosedRange<Date>) -> PromotionCard? {
        guard let active = eligibleEntries(during: interval), !active.isEmpty else { return nil }
        let index = Int(floor(interval.lowerBound.timeIntervalSince1970 / 60)
            .truncatingRemainder(dividingBy: Double(active.count)))
        return active[index < 0 ? index + active.count : index].card
    }

    /// Rotation may change during a press; eligibility must still hold for that exact creative.
    public func permits(_ card: PromotionCard, throughout interval: ClosedRange<Date>) -> Bool {
        eligibleEntries(during: interval)?.contains(where: { $0.card == card }) == true
    }

    private func eligibleEntries(during interval: ClosedRange<Date>) -> [Entry]? {
        guard interval.lowerBound.timeIntervalSince1970.isFinite, interval.upperBound.timeIntervalSince1970.isFinite,
              enabled, interval.upperBound < validUntil,
              validFrom.map({ interval.lowerBound >= $0 }) ?? true else { return nil }
        let possible = entries.filter { $0.startsAt <= interval.upperBound && interval.lowerBound < $0.endsAt }
        guard Set(possible.map(\.card.target)).count == possible.count else { return nil }
        return possible.filter { $0.startsAt <= interval.lowerBound && interval.upperBound < $0.endsAt }
    }

    public func nextUpdate(after date: Date) -> Date? {
        let seconds = date.timeIntervalSince1970
        guard seconds.isFinite, enabled, date < validUntil, !entries.isEmpty else { return nil }
        if let validFrom, date < validFrom { return validFrom < validUntil ? validFrom : nil }
        var next = validUntil
        for entry in entries {
            if entry.startsAt > date { next = min(next, entry.startsAt) }
            if entry.endsAt > date { next = min(next, entry.endsAt) }
        }
        let active = entries.filter { $0.startsAt <= date && date < $0.endsAt }
        if active.count > 1, Set(active.map(\.card.target)).count == active.count {
            let minute = Date(timeIntervalSince1970: (floor(seconds / 60) + 1) * 60)
            if minute > date { next = min(next, minute) }
        }
        return next > date ? next : nil
    }

    public func nextUpdate(after interval: ClosedRange<Date>) -> Date? {
        let date = interval.lowerBound, uncertainty = interval.upperBound.timeIntervalSince(date)
        guard date.timeIntervalSince1970.isFinite, interval.upperBound.timeIntervalSince1970.isFinite,
              enabled, interval.upperBound < validUntil, !entries.isEmpty else { return nil }
        if let validFrom, date < validFrom { return validFrom < validUntil.addingTimeInterval(-uncertainty) ? validFrom : nil }
        var next = validUntil.addingTimeInterval(-uncertainty)
        for entry in entries {
            if entry.startsAt > date { next = min(next, entry.startsAt) }
            let safeEnd = entry.endsAt.addingTimeInterval(-uncertainty)
            if safeEnd > date { next = min(next, safeEnd) }
        }
        if let active = eligibleEntries(during: interval), active.count > 1 {
            next = min(next, Date(timeIntervalSince1970: (floor(date.timeIntervalSince1970 / 60) + 1) * 60))
        }
        return next > date ? next : nil
    }
}
