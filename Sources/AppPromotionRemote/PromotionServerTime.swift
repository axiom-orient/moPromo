#if !os(Linux)
import Foundation

public enum PromotionTimeError: Error, Equatable, Sendable {
    case invalidProof, cachedResponse, expiredFeed
}

/// One request's transient proof. No wall-clock reading, persistent cache or device identifier.
struct PromotionServerTime: Sendable {
    let servedAt: Date
    let receivedAt: ContinuousClock.Instant
    let deadline: ContinuousClock.Instant
    let leaseSeconds: Int
    private let uncertainty: TimeInterval

    init(response: HTTPURLResponse, nonce: String, startedAt: ContinuousClock.Instant,
         receivedAt: ContinuousClock.Instant) throws {
        guard response.value(forHTTPHeaderField: "X-AppPromotion-Request") == nonce,
              let rawTime = response.value(forHTTPHeaderField: "X-AppPromotion-Time"),
              rawTime.utf8.allSatisfy({ (48...57).contains($0) }),
              let milliseconds = Int64(rawTime), (0...253_402_300_799_999).contains(milliseconds),
              let rawLease = response.value(forHTTPHeaderField: "X-AppPromotion-Lease-Seconds"),
              rawLease.utf8.allSatisfy({ (48...57).contains($0) }),
              let seconds = Int(rawLease), (1...300).contains(seconds),
              response.value(forHTTPHeaderField: "Cache-Control")?.lowercased().split(separator: ",")
                .contains(where: { $0.trimmingCharacters(in: .whitespaces) == "no-store" }) == true else {
            throw PromotionTimeError.invalidProof
        }
        if let age = response.value(forHTTPHeaderField: "Age") {
            guard !age.isEmpty, age.utf8.allSatisfy({ (48...57).contains($0) }), Int(age) == 0 else {
                throw PromotionTimeError.cachedResponse
            }
        }
        let elapsed = Self.seconds(startedAt.duration(to: receivedAt))
        guard elapsed >= 0, elapsed.isFinite, elapsed < Double(seconds) else { throw PromotionTimeError.expiredFeed }
        servedAt = Date(timeIntervalSince1970: Double(milliseconds) / 1_000)
        self.receivedAt = receivedAt
        deadline = startedAt.advanced(by: .seconds(seconds))
        leaseSeconds = seconds
        // Full round trip plus one second of headroom on each side. This is not
        // a hardware clock-drift guarantee or an assumption of symmetric delays.
        uncertainty = elapsed + 2
    }

    func window(at instant: ContinuousClock.Instant) -> ClosedRange<Date>? {
        let elapsed = Self.seconds(receivedAt.duration(to: instant))
        guard elapsed >= 0, elapsed.isFinite else { return nil }
        let lower = servedAt.addingTimeInterval(elapsed - 1)
        return lower...lower.addingTimeInterval(uncertainty)
    }

    func remaining(at instant: ContinuousClock.Instant) -> TimeInterval {
        max(0, Self.seconds(instant.duration(to: deadline)))
    }

    private static func seconds(_ duration: Duration) -> TimeInterval {
        let parts = duration.components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }
}
#endif
