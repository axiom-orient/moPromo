#if canImport(SwiftUI)
import MoPromo
import MoPromoRemote
import Foundation
import SwiftUI

/// Wrap the existing screen and insert the optional advertisement as an actual row.
/// This boundary owns only transient ad retrieval; it never touches the app's Store or records.
@MainActor
public struct PromotionPlacement<Content: View>: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.locale) private var locale
    @State private var loaded: Loaded?
    @State private var imageCache = PromotionImageCache()

    private let configuration: PromotionConfiguration
    private let isEnabled: Bool
    private let style: PromotionCardView.Style
    private let placement: PromotionEvent.Placement
    private let layoutPolicy: PromotionLayoutPolicy
    private let iconRenderer: PromotionIconRenderer?
    private let creativeRenderer: PromotionCreativeRenderer?
    private let about: (PromotionCard) -> Void
    private let onFailure: (any Error) -> Void
    private let onEvent: (PromotionEvent) -> Void
    private let content: (PromotionAdvertisement?) -> Content

    public init(configuration: PromotionConfiguration, isEnabled: Bool = true,
                style: PromotionCardView.Style = .standard,
                placement: PromotionEvent.Placement = .other,
                layoutPolicy: PromotionLayoutPolicy = .catalog, iconRenderer: PromotionIconRenderer? = nil,
                creativeRenderer: PromotionCreativeRenderer? = nil,
                about: @escaping (PromotionCard) -> Void,
                onFailure: @escaping (any Error) -> Void,
                onEvent: @escaping (PromotionEvent) -> Void = { _ in },
                @ViewBuilder content: @escaping (PromotionAdvertisement?) -> Content) {
        self.configuration = configuration; self.isEnabled = isEnabled; self.style = style
        self.placement = placement; self.about = about; self.onFailure = onFailure
        self.layoutPolicy = layoutPolicy; self.iconRenderer = iconRenderer
        self.creativeRenderer = creativeRenderer
        self.onEvent = onEvent; self.content = content
    }

    public var body: some View {
        let usesServerTime = configuration.clockPolicy == .server
        let serverCard = usesServerTime ? currentServerCard : nil
        PromotionTimeline(optionalRotation: usesServerTime ? nil : currentRotation) { deviceCard in
            let card = usesServerTime ? serverCard : deviceCard
            content(advertisement(for: card))
        }
        .task(id: Request(configuration: configuration, active: active)) { await receive() }
        .onDisappear { imageCache.removeAll() }
    }

    private var active: Bool { isEnabled && scenePhase == .active }
    private func advertisement(for card: PromotionCard?) -> PromotionAdvertisement? {
        guard let card else { return nil }
        return PromotionAdvertisement(card: card, host: configuration.host,
            placement: placement, client: client, imageCache: imageCache, language: locale.identifier,
            style: style, layoutPolicy: layoutPolicy, iconRenderer: iconRenderer, creativeRenderer: creativeRenderer,
            about: about, onFailure: onFailure, onEvent: onEvent,
            permitsOpening: permitsOpening)
    }
    private var client: PromotionFeedClient {
        PromotionFeedClient(endpoint: configuration.endpoint, clockPolicy: configuration.clockPolicy)
    }
    private var currentServerCard: PromotionCard? {
        guard active, let loaded, loaded.configuration == configuration,
              let card = loaded.feed.serverCard(host: configuration.host, language: locale.identifier, at: loaded.sampledAt),
              loaded.feed.permitsServerCard(card, host: configuration.host, language: locale.identifier) else { return nil }
        return card
    }
    private func permitsOpening(_ displayed: PromotionCard) -> Bool {
        guard configuration.clockPolicy == .server else { return true }
        guard active, let loaded, loaded.configuration == configuration else { return false }
        return loaded.feed.permitsServerCard(displayed, host: configuration.host, language: locale.identifier)
    }
    private var currentRotation: PromotionRotation? {
        guard active, let loaded, loaded.configuration == configuration else { return nil }
        return loaded.feed.rotation(host: configuration.host, language: locale.identifier)
    }

    private func receive() async {
        guard !Task.isCancelled else { return }
        loaded = nil
        imageCache.removeAll()
        guard active else { return }
        do {
            while !Task.isCancelled {
                let feed = try await client.fetch()
                try Task.checkCancellation()
                guard [3, 4].contains(feed.catalog.schemaVersion) else { throw PromotionCatalog.ReadError.unsupportedSchema }
                if configuration.clockPolicy == .server {
                    while let delay = feed.serverUpdateDelay(host: configuration.host, language: locale.identifier) {
                        loaded = Loaded(configuration: configuration, feed: feed, sampledAt: ContinuousClock.now)
                        try await ContinuousClock().sleep(for: .seconds(delay), tolerance: .zero)
                        try Task.checkCancellation()
                    }
                    loaded = nil
                    guard !feed.serverCatalogHasExpired() else { return }
                    continue
                }
                loaded = Loaded(configuration: configuration, feed: feed, sampledAt: ContinuousClock.now)
                let remaining = feed.expiresAt.timeIntervalSinceNow
                guard remaining > 0 else { return }
                // Renew only a successful live lease, never a failed request or expired catalog.
                try await Task.sleep(for: .seconds(remaining))
                try Task.checkCancellation()
                loaded = nil
                guard Date() < feed.catalog.validUntil else { return }
            }
        } catch {
            guard !Task.isCancelled else { return }
            loaded = nil
            imageCache.removeAll()
            onFailure(error)
        }
    }

    private struct Loaded {
        let configuration: PromotionConfiguration
        let feed: PromotionFeed
        let sampledAt: ContinuousClock.Instant
    }
    private struct Request: Equatable {
        let configuration: PromotionConfiguration
        let active: Bool
    }
}

/// The exact selected card with its optional verified icon and system HTTPS action.
/// Created by PromotionPlacement; adding this value to the host layout adds one ad row.
@MainActor
public struct PromotionAdvertisement: View {
    public let card: PromotionCard
    fileprivate let host: PromotionAppID
    fileprivate let placement: PromotionEvent.Placement
    fileprivate let client: PromotionFeedClient
    fileprivate let imageCache: PromotionImageCache
    fileprivate let language: String
    fileprivate let style: PromotionCardView.Style
    fileprivate let layoutPolicy: PromotionLayoutPolicy
    fileprivate let iconRenderer: PromotionIconRenderer?
    fileprivate let creativeRenderer: PromotionCreativeRenderer?
    fileprivate let about: (PromotionCard) -> Void
    fileprivate let onFailure: (any Error) -> Void
    fileprivate let onEvent: (PromotionEvent) -> Void
    fileprivate let permitsOpening: @MainActor (PromotionCard) -> Bool

    @Environment(\.openURL) private var openURL
    @State private var artwork: Artwork?
    @State private var creative: Artwork?

    public enum InteractionError: Error, Sendable { case destinationNotOpened }

    fileprivate init(card: PromotionCard, host: PromotionAppID,
                     placement: PromotionEvent.Placement, client: PromotionFeedClient,
                     imageCache: PromotionImageCache, language: String,
                     style: PromotionCardView.Style, layoutPolicy: PromotionLayoutPolicy, iconRenderer: PromotionIconRenderer?,
                     creativeRenderer: PromotionCreativeRenderer?,
                     about: @escaping (PromotionCard) -> Void,
                     onFailure: @escaping (any Error) -> Void,
                     onEvent: @escaping (PromotionEvent) -> Void,
                     permitsOpening: @escaping @MainActor (PromotionCard) -> Bool) {
        self.card = card; self.host = host; self.placement = placement
        self.client = client; self.imageCache = imageCache
        self.language = language; self.style = style
        self.layoutPolicy = layoutPolicy; self.iconRenderer = iconRenderer
        self.creativeRenderer = creativeRenderer
        self.about = about; self.onFailure = onFailure; self.onEvent = onEvent
        self.permitsOpening = permitsOpening
    }

    public var body: some View {
        PromotionCardView(card: card, language: language, style: style,
                          presentation: .advertisement(open: open, about: showInformation),
                          icon: artwork.flatMap { $0.asset == card.icon ? $0.image : nil },
                          artwork: creative.flatMap { $0.asset == card.artwork ? $0.image : nil },
                          layoutPolicy: layoutPolicy, iconRenderer: iconRenderer,
                          creativeRenderer: creativeRenderer, onRenderingFailure: onFailure)
            .task(id: card.icon) { await receiveArtwork() }
            .task(id: card.artwork) { await receiveCreative() }
    }

    private func open(_ displayed: PromotionCard) {
        emit(.adClick, .requested, card: displayed)
        guard permitsOpening(displayed) else {
            emit(.adOpen, .blocked, card: displayed)
            onFailure(PromotionTimeError.expiredFeed)
            return
        }
        guard let destination = displayed.destinationURL else { return }
        openURL(destination) { accepted in
            emit(.adOpen, accepted ? .accepted : .failed, card: displayed)
            if !accepted { onFailure(InteractionError.destinationNotOpened) }
        }
    }

    private func showInformation(_ displayed: PromotionCard) {
        emit(.adInfo, .requested, card: displayed)
        about(displayed)
    }

    private func emit(_ name: PromotionEvent.Name, _ result: PromotionEvent.Result, card: PromotionCard) {
        guard let event = try? PromotionEvent(name: name, result: result, card: card,
                                              host: host, placement: placement) else { return }
        onEvent(event)
    }

    private func receiveArtwork() async {
        guard !Task.isCancelled else { return }
        artwork = nil
        guard let asset = card.icon else { return }
        do {
            let image = try await imageCache.image(asset, kind: .icon, client: client)
            try Task.checkCancellation()
            artwork = Artwork(asset: asset, image: image)
        } catch {
            // The same campaign remains a valid text card; report the omitted optional artwork.
            guard !Task.isCancelled, !(error is CancellationError) else { return }
            onFailure(error)
        }
    }

    private func receiveCreative() async {
        guard !Task.isCancelled else { return }
        creative = nil
        guard let asset = card.artwork else { return }
        do {
            let image = try await imageCache.image(asset, kind: .artwork, client: client)
            try Task.checkCancellation()
            creative = Artwork(asset: asset, image: image)
        } catch {
            guard !Task.isCancelled, !(error is CancellationError) else { return }
            onFailure(error)
        }
    }

    private struct Artwork {
        let asset: PromotionAsset
        let image: Image
    }
}
#endif
