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

    private var timing: PromotionStoryTiming { story.timing }
    private var time: Double { effectiveProgress * timing.duration }

    private func ease(_ start: Double, _ end: Double) -> Double {
        let value = min(1, max(0, (time - start) / (end - start)))
        return value * value * (3 - 2 * value)
    }

    var body: some View {
        let key = identity
        GeometryReader { geometry in
            let width = geometry.size.width
            let top = context.contentInsets.top
            let start = context.contentInsets.leading
            ZStack(alignment: .topLeading) {
                if allowed, !failed, progress < 1 || completed == key {
                    PromotionStoryArtwork(motif: story.motif,
                        progress: 0.28 + 0.28 * ease(timing.payoffStart, timing.payoffSettled),
                        ink: context.ink, surface: context.surface)
                        .offset(x: start, y: top)
                        .opacity(1 - ease(timing.payoffExit, timing.payoffExit + timing.exitDuration))
                    setupCaption(key: key)
                        .frame(width: readingWidth, height: 54, alignment: .topLeading)
                        .clipped().offset(x: start + 84, y: top)
                        .opacity(1 - ease(timing.setupEnd, timing.payoffStart))
                    caption(story.payoff, width: readingWidth, prominent: true)
                        .mask(alignment: .leading) {
                            Rectangle().scaleEffect(x: ease(timing.payoffStart, timing.payoffStart + 0.35), anchor: .leading)
                        }
                        .opacity(ease(timing.payoffStart, timing.payoffStart + 0.15) *
                                 (1 - ease(timing.payoffExit, timing.payoffExit + timing.exitDuration)))
                        .offset(x: start + 84, y: top)
                    Text(verbatim: story.closing)
                        .font(story.closing == story.source ? context.body : context.title.weight(.bold))
                        .foregroundStyle(context.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(width: max(1, width - start - context.contentInsets.trailing), height: 54, alignment: .leading)
                        .opacity(ease(timing.closingStart, timing.closingSettled))
                        .offset(x: start, y: top)
                } else {
                    caption(story.source, width: width - start - context.contentInsets.trailing, prominent: false)
                        .offset(x: start, y: top)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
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
        let dust = CGFloat(min(1, max(0, (time - timing.dustStart) / timing.dustDuration)))
        return ZStack(alignment: .topLeading) {
            caption(story.setup, width: readingWidth, prominent: true)
                .mask(alignment: .leading) {
                    Rectangle().scaleEffect(x: ease(0, timing.setupReveal), anchor: .leading)
                }
                .opacity(presented ? 1 - Double(dust) : 1)
            if let prepared, prepared.identity == key, allowed, time < timing.payoffStart, !failed {
                DustView(source: prepared.source, progress: dust,
                         configuration: prepared.dust,
                         onFailure: { fail($0, key) },
                         onPresented: {
                             guard activeKey == key, allowed, !presented, !failed else { return }
                             presented = true; onEvent(context.card, .dustPresented)
                         })
                    .opacity(time >= timing.dustStart ? 1 : 0)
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
            onEvent(context.card, .started)
            let clock = ContinuousClock()
            var previous = clock.now
            var elapsed: Double = 0
            var wait: Double = 0
            while elapsed < timing.duration {
                try await clock.sleep(for: .milliseconds(16))
                try Task.checkCancellation()
                guard activeKey == key, allowed, !failed else { return }
                let now = clock.now
                let delta = previous.duration(to: now).components
                previous = now
                let seconds = Double(delta.seconds) + Double(delta.attoseconds) / 1e18
                if elapsed >= timing.dustStart && !presented {
                    wait += seconds
                    if wait > 0.8 { throw Failure.presentationTimedOut }
                } else { elapsed += min(seconds, 0.05) }
                progress = min(1, elapsed / timing.duration)
                if elapsed >= timing.closingSettled { stage(.resolution) }
                else if elapsed >= timing.payoffExit { stage(.payoffExit) }
                else if elapsed >= timing.payoffSettled { stage(.payoff) }
                else if elapsed >= timing.dustStart { stage(.setupExit) }
                else if elapsed >= timing.setupReveal { stage(.setup) }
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
