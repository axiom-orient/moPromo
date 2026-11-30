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
    private struct Loading {
        let id: UUID
        let task: Task<Data, Error>
    }

    private let maximumBytes = 4 * 1024 * 1024
    private let maximumEntries = 16
    private var generation = UUID()
    private var entries: [PromotionImageKey: Data] = [:]
    private var recency: [PromotionImageKey] = []
    private var byteCount = 0
    private var loading: [PromotionImageKey: Loading] = [:]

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
        let request: Loading
        if let existing = loading[key] {
            request = existing
        } else {
            request = Loading(id: UUID(), task: Task {
                switch kind {
                case .icon: return try await client.fetchImage(asset)
                case .artwork: return try await client.fetchArtwork(asset)
                }
            })
            loading[key] = request
        }
        do {
            let data = try await request.task.value
            try Task.checkCancellation()
            guard generation == admittedGeneration else { throw CancellationError() }
            // Network MIME/hash and role-specific image validation must all pass.
            let image = try kind.decode(data)
            insert(data, for: key)
            finish(key, request: request.id)
            return image
        } catch {
            finish(key, request: request.id)
            guard generation == admittedGeneration else { throw CancellationError() }
            throw error
        }
    }

    func removeAll() {
        generation = UUID()
        for request in loading.values { request.task.cancel() }
        loading.removeAll()
        entries.removeAll()
        recency.removeAll()
        byteCount = 0
    }

    private func finish(_ key: PromotionImageKey, request: UUID) {
        if loading[key]?.id == request { loading.removeValue(forKey: key) }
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
