#if !os(Linux)
import Foundation
import CryptoKit
import AppPromotion

/// A successfully read catalog and its in-memory freshness lease; never a persistent ad cache.
public struct PromotionFeed: Sendable {
    public let catalog: PromotionCatalog
    public let fetchedAt: Date
    public let expiresAt: Date
    private let serverTime: PromotionServerTime?

    init(catalog: PromotionCatalog, fetchedAt: Date, expiresAt: Date, serverTime: PromotionServerTime? = nil) {
        self.catalog = catalog; self.fetchedAt = fetchedAt; self.expiresAt = expiresAt; self.serverTime = serverTime
    }

    init(catalog: PromotionCatalog, serverTime: PromotionServerTime) {
        self.init(catalog: catalog, fetchedAt: serverTime.servedAt,
                  expiresAt: min(catalog.validUntil, serverTime.servedAt.addingTimeInterval(Double(serverTime.leaseSeconds))),
                  serverTime: serverTime)
    }

    public func serverCard(host: PromotionAppID, language: String,
                           at instant: ContinuousClock.Instant = ContinuousClock.now) -> PromotionCard? {
        guard let interval = serverWindow(at: instant) else { return nil }
        return catalog.rotation(host: host, language: language, notAfter: expiresAt).card(validThroughout: interval)
    }

    public func permitsServerCard(_ card: PromotionCard, host: PromotionAppID, language: String,
                                  at instant: ContinuousClock.Instant = ContinuousClock.now) -> Bool {
        guard let interval = serverWindow(at: instant) else { return false }
        return catalog.rotation(host: host, language: language, notAfter: expiresAt).permits(card, throughout: interval)
    }

    public func serverUpdateDelay(host: PromotionAppID, language: String,
                                  at instant: ContinuousClock.Instant = ContinuousClock.now) -> TimeInterval? {
        guard let interval = serverWindow(at: instant), let serverTime else { return nil }
        let remaining = min(serverTime.remaining(at: instant), expiresAt.timeIntervalSince(interval.upperBound))
        let next = catalog.rotation(host: host, language: language, notAfter: expiresAt).nextUpdate(after: interval)
        return min(remaining, max(0.001, next?.timeIntervalSince(interval.lowerBound) ?? remaining))
    }

    public func serverCatalogHasExpired(at instant: ContinuousClock.Instant = ContinuousClock.now) -> Bool {
        guard let interval = serverTime?.window(at: instant) else { return true }
        return interval.upperBound >= catalog.validUntil
    }

    fileprivate func serverWindow(at instant: ContinuousClock.Instant) -> ClosedRange<Date>? {
        guard let serverTime, serverTime.remaining(at: instant) > 0,
              let interval = serverTime.window(at: instant), interval.upperBound < expiresAt else { return nil }
        return interval
    }

    public func rotation(host: PromotionAppID, targets: [PromotionTarget], language: String) -> PromotionRotation {
        catalog.rotation(host: host, targets: targets, language: language,
                         notAfter: expiresAt, notBefore: fetchedAt)
    }

    public func rotation(host: PromotionAppID, language: String) -> PromotionRotation {
        catalog.rotation(host: host, language: language, notAfter: expiresAt, notBefore: fetchedAt)
    }
}

/// Public static hosting works with Cloudflare, Firebase Hosting or another approved HTTPS origin.
/// The client sends no host-app ID, locale, account identity or telemetry and does not retry.
public struct PromotionFeedClient: Sendable {
    public let endpoint: PromotionEndpoint
    public let clockPolicy: PromotionClockPolicy

    public init(endpoint: PromotionEndpoint, clockPolicy: PromotionClockPolicy = .device) {
        self.endpoint = endpoint
        self.clockPolicy = clockPolicy
    }

    public func fetch() async throws -> PromotionFeed {
        let nonce = clockPolicy == .server ? UUID().uuidString.lowercased() : nil
        let response = try await Self.read(endpoint.url, contentType: "application/json", maximumBytes: 128 * 1024, nonce: nonce)
        let catalog = try PromotionCatalog(data: response.data)
        if let nonce {
            guard [3, 4].contains(catalog.schemaVersion) else { throw PromotionCatalog.ReadError.unsupportedSchema }
            let timing = try PromotionServerTime(response: response.http, nonce: nonce,
                startedAt: response.startedAt, receivedAt: response.receivedAt)
            let feed = PromotionFeed(catalog: catalog, serverTime: timing)
            guard feed.serverWindow(at: response.receivedAt) != nil else { throw PromotionTimeError.expiredFeed }
            return feed
        }
        let fetchedAt = Date()
        return PromotionFeed(catalog: catalog, fetchedAt: fetchedAt,
                             expiresAt: min(catalog.validUntil, fetchedAt.addingTimeInterval(300)))
    }

    /// Reads immutable artwork bytes. A cached image never authorizes displaying an expired card.
    public func fetchImage(_ asset: PromotionAsset) async throws -> Data {
        try await fetchAsset(asset, maximumBytes: 96 * 1024)
    }

    public func fetchArtwork(_ asset: PromotionAsset) async throws -> Data {
        try await fetchAsset(asset, maximumBytes: 512 * 1024)
    }

    private func fetchAsset(_ asset: PromotionAsset, maximumBytes: Int) async throws -> Data {
        let url = try endpoint.imageURL(for: asset)
        let type = asset.path.hasSuffix(".png") ? "image/png" : "image/jpeg"
        let data = try await Self.read(url, contentType: type, maximumBytes: maximumBytes).data
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard digest == asset.sha256 else { throw PromotionRemoteError.checksumMismatch }
        return data
    }

    private struct ReadResult {
        let data: Data
        let http: HTTPURLResponse
        let startedAt: ContinuousClock.Instant
        let receivedAt: ContinuousClock.Instant
    }

    private static func read(_ url: URL, contentType: String, maximumBytes: Int, nonce: String? = nil) async throws -> ReadResult {
        try Task.checkCancellation()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 3
        configuration.timeoutIntervalForResource = 3
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 3)
        request.httpMethod = "GET"
        request.setValue(contentType, forHTTPHeaderField: "Accept")
        request.setValue("*", forHTTPHeaderField: "Accept-Language")
        request.setValue("AppPromotion/0.1", forHTTPHeaderField: "User-Agent")
        request.setValue("no-cache, no-store", forHTTPHeaderField: "Cache-Control")
        if let nonce { request.setValue(nonce, forHTTPHeaderField: "X-AppPromotion-Request") }
        let startedAt = ContinuousClock.now
        let (bytes, response) = try await session.bytes(for: request, delegate: RejectRedirects())
        guard let http = response as? HTTPURLResponse else { throw PromotionRemoteError.invalidResponse }
        if (300...399).contains(http.statusCode) { throw PromotionRemoteError.redirectRejected }
        guard http.statusCode == 200 else { throw PromotionRemoteError.httpStatus(http.statusCode) }
        guard http.url == url else { throw PromotionRemoteError.invalidResponse }
        guard http.mimeType?.lowercased() == contentType else { throw PromotionRemoteError.unexpectedContentType }
        guard http.expectedContentLength <= Int64(maximumBytes) else {
            throw PromotionRemoteError.sizeLimit(maximumBytes)
        }
        var data = Data()
        if http.expectedContentLength > 0 { data.reserveCapacity(Int(http.expectedContentLength)) }
        for try await byte in bytes {
            try Task.checkCancellation()
            guard data.count < maximumBytes else { throw PromotionRemoteError.sizeLimit(maximumBytes) }
            data.append(byte)
        }
        try Task.checkCancellation()
        return ReadResult(data: data, http: http, startedAt: startedAt, receivedAt: ContinuousClock.now)
    }

    private final class RejectRedirects: NSObject, URLSessionTaskDelegate, Sendable {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest) async -> URLRequest? {
            nil
        }
    }
}
#endif
