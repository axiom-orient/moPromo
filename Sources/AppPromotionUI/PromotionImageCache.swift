#if canImport(SwiftUI)
import AppPromotion
import AppPromotionRemote
import Foundation
import SwiftUI

enum PromotionImageKind: Hashable, Sendable {
    case icon, artwork

    @MainActor func decode(_ data: Data) throws -> Image {
        switch self {
        case .icon: return try PromotionArtwork.image(data: data)
        case .artwork: return try PromotionArtwork.creative(data: data)
        }
    }
}

private struct PromotionImageKey: Hashable {
    let endpoint: URL
    let path: String
    let digest: String
    let kind: PromotionImageKind
}

/// Placement-owned verified bytes, never a source of campaign eligibility.
/// No disk cache, failed-result cache, retry, or decoded-image retention.
@MainActor final class PromotionImageCache {
    private let maximumBytes = 4 * 1024 * 1024
    private let maximumEntries = 16
    private var generation = UUID()
    private var entries: [PromotionImageKey: Data] = [:]
    private var recency: [PromotionImageKey] = []
    private var byteCount = 0

    func image(_ asset: PromotionAsset, kind: PromotionImageKind,
               client: PromotionFeedClient) async throws -> Image {
        try Task.checkCancellation()
        let key = PromotionImageKey(endpoint: client.endpoint.url, path: asset.path,
                                    digest: asset.sha256, kind: kind)
        if let data = entries[key] {
            touch(key)
            return try kind.decode(data)
        }
        let admittedGeneration = generation
        let data: Data
        // The SwiftUI view task continues to own cancellation of this request.
        // Completed bytes are reused; no detached download outlives its caller.
        switch kind {
        case .icon: data = try await client.fetchImage(asset)
        case .artwork: data = try await client.fetchArtwork(asset)
        }
        try Task.checkCancellation()
        guard generation == admittedGeneration else { throw CancellationError() }
        let image = try kind.decode(data)
        insert(data, for: key)
        return image
    }

    func removeAll() {
        generation = UUID()
        entries.removeAll()
        recency.removeAll()
        byteCount = 0
    }

    private func touch(_ key: PromotionImageKey) {
        recency.removeAll { $0 == key }
        recency.append(key)
    }

    private func insert(_ data: Data, for key: PromotionImageKey) {
        guard data.count <= maximumBytes else { return }
        if let previous = entries.removeValue(forKey: key) { byteCount -= previous.count }
        recency.removeAll { $0 == key }
        while byteCount + data.count > maximumBytes || entries.count >= maximumEntries {
            guard let oldest = recency.first else { break }
            recency.removeFirst()
            if let removed = entries.removeValue(forKey: oldest) { byteCount -= removed.count }
        }
        entries[key] = data
        byteCount += data.count
        touch(key)
    }
}
#endif
