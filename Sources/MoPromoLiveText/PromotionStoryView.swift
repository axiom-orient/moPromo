#if os(iOS)
import DustKit
import Foundation
import MoPromo
import MoPromoUI
import SwiftUI
import UIKit

@MainActor
struct PromotionStoryView: View {
    let context: PromotionCreativeRenderer.Context
    let story: PromotionStory
    let isEnabled: Bool
    let onEvent: (PromotionCard, PromotionMotionEvent) -> Void
    let onStage: (PromotionCard, PromotionStoryStage) -> Void
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme
    @State private var visible = false
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var prepared: Preparation?
    @State private var played: Identity?
    @State private var completed: Identity?
    @State private var activeKey: Identity?
    @State private var progress: Double = 1
    @State private var readingWidth: CGFloat = 197
    @State private var presented = false
    @State private var failed = false
    @State private var lastStage: PromotionStoryStage?

    private struct Identity: Hashable {
        let campaign: String
        let story: PromotionStory
        let iconSHA: String?
        let dark: Bool
        let ink: Color
        let width: CGFloat
    }
    private struct Activity: Equatable { let identity: Identity; let allowed: Bool }
    private struct Preparation {
        let identity: Identity
        let source: DustSource
        let dust: DustConfiguration
    }
    private enum Failure: Error { case presentationTimedOut, textSnapshotUnavailable }
    private var identity: Identity {
        .init(campaign: context.card.id, story: story, iconSHA: context.card.icon?.sha256,
              dark: colorScheme == .dark, ink: context.ink, width: readingWidth)
    }
    private var allowed: Bool {
        isEnabled && visible && scenePhase == .active && !reduceMotion && !lowPower && !context.isPressed
    }
    private var effectiveProgress: Double { allowed && !failed ? progress : 1 }

    private func ease(_ start: Double, _ end: Double) -> Double {
        let value = min(1, max(0, (effectiveProgress - start) / (end - start)))
        return value * value * (3 - 2 * value)
    }

    var body: some View {
        let key = identity
        GeometryReader { geometry in
            let width = geometry.size.width
            let top = context.contentInsets.top
            let start = context.contentInsets.leading
            ZStack(alignment: .topLeading) {
                context.accent.opacity(0.035 * sin(effectiveProgress * .pi))
                PromotionStoryArtwork(motif: story.motif, progress: effectiveProgress,
                                      ink: context.ink, surface: context.surface, inset: 0)
                    .frame(width: 68, height: 54).clipped()
                    .offset(x: start, y: top)
                    .opacity(1 - ease(0.74, 0.77))
                setupCaption(key: key)
                    .frame(width: readingWidth, height: 54, alignment: .topLeading)
                    .clipped().offset(x: start + 84, y: top)
                    .opacity(1 - ease(0.35, 0.37))
                caption(story.payoff, width: width - start - 84 - context.contentInsets.trailing, prominent: true)
                    .offset(x: start + 84, y: top)
                    .mask(alignment: .leading) {
                        Rectangle().scaleEffect(x: ease(0.38, 0.44), anchor: .leading)
                    }
                    .opacity(ease(0.38, 0.41) * (1 - ease(0.72, 0.74)))
                caption(story.source, width: width - start - context.contentInsets.trailing, prominent: false)
                    .offset(x: start, y: top)
                    .opacity(ease(0.78, 0.84))

            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped().allowsHitTesting(false).accessibilityHidden(true)
            .onChange(of: width, initial: true) { _, value in
                readingWidth = max(1, value - start - 84 - context.contentInsets.trailing)
            }
            .background {
                PromotionMotionVisibility(globalFrame: geometry.frame(in: .global)) { visible = $0 }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onDisappear { activeKey = nil }
        .task(id: Activity(identity: key, allowed: allowed)) { await play(key) }
    }

    private func caption(_ text: String, width: CGFloat, prominent: Bool) -> some View {
        Text(verbatim: text)
            .font(context.body.weight(prominent ? .semibold : .regular)).foregroundStyle(context.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: max(1, width), alignment: .leading)

    }

    private func setupCaption(key: Identity) -> some View {
        let dust = CGFloat(min(1, max(0, (effectiveProgress - 0.27) / 0.08)))
        return ZStack(alignment: .topLeading) {
            caption(story.setup, width: readingWidth, prominent: true)
                .mask(alignment: .leading) {
                    Rectangle().scaleEffect(x: ease(0, 0.08), anchor: .leading)
                }
                .opacity(presented ? 1 - Double(dust) : 1)
            if let prepared, prepared.identity == key, allowed, effectiveProgress < 0.37, !failed {
                DustView(source: prepared.source, progress: dust,
                         configuration: prepared.dust,
                         onFailure: { fail($0, key) },
                         onPresented: {
                             guard activeKey == key, allowed, !presented, !failed else { return }
                             presented = true; onEvent(context.card, .dustPresented)
                         })
                    .opacity(effectiveProgress >= 0.27 ? 1 : 0)
            }
        }
    }

    private func prepare(_ key: Identity) throws -> Preparation {
        let renderer = ImageRenderer(content:
            caption(story.setup, width: key.width, prominent: true)
                .frame(width: key.width, height: 54, alignment: .topLeading)
                .environment(\.colorScheme, colorScheme))
        renderer.scale = min(displayScale, 2)
        guard let image = renderer.uiImage else { throw Failure.textSnapshotUnavailable }
        return try Preparation(identity: key, source: DustSource(image: image),
            dust: DustConfiguration(direction: .init(dx: 1, dy: -0.15), distance: 8,
                                    particleSize: 1, maximumParticleCount: 256))
    }

    private func stage(_ value: PromotionStoryStage) {
        guard lastStage != value else { return }
        lastStage = value; onStage(context.card, value)
    }

    private func play(_ key: Identity) async {
        guard !Task.isCancelled else { return }
        activeKey = key
        guard allowed else {
            progress = 1; stage(.still)
            if !isEnabled || reduceMotion || lowPower { onEvent(context.card, .skipped) }
            return
        }
        guard played != key else { progress = 1; stage(completed == key ? .complete : .still); return }
        played = key; presented = false; failed = false; lastStage = nil
        do {
            prepared = try prepare(key)
            onEvent(context.card, .prepared)
            try Task.checkCancellation()
            guard activeKey == key, allowed else { return }
            progress = 0
            onEvent(context.card, .started); stage(.setup)
            let clock = ContinuousClock()
            var previous = clock.now
            var elapsed: Double = 0
            var wait: Double = 0
            while elapsed < 6 {
                try await clock.sleep(for: .milliseconds(16))
                try Task.checkCancellation()
                guard activeKey == key, allowed, !failed else { return }
                let now = clock.now
                let delta = previous.duration(to: now).components
                previous = now
                let seconds = Double(delta.seconds) + Double(delta.attoseconds) / 1e18
                if progress >= 0.27 && !presented {
                    wait += seconds
                    if wait > 0.8 { throw Failure.presentationTimedOut }
                } else { elapsed += min(seconds, 0.05) }
                progress = min(1, elapsed / 6)
                if progress >= 0.86 { stage(.resolution) }
                else if progress >= 0.46 { stage(.payoff) }
            }
            progress = 1; completed = key; stage(.complete); onEvent(context.card, .completed)
        } catch is CancellationError {
            if activeKey == key { progress = 1 }
        } catch { fail(error, key) }
    }

    private func fail(_ error: any Error, _ key: Identity) {
        guard activeKey == key, !failed else { return }
        failed = true; progress = 1; stage(.still)
        context.reportFailure(error); onEvent(context.card, .failed)
    }
}
#endif
