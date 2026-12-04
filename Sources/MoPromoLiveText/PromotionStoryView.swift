#if os(iOS)
import DustKit
import Foundation
import LiveTextApple
import LiveTextPresentation
import LiveTextWritingUI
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
    @State private var writing = InlineRenderRevealPhase.complete
    @State private var presented = false
    @State private var failed = false
    @State private var lastStage: PromotionStoryStage?

    private struct Identity: Hashable {
        let campaign: String
        let story: PromotionStory
        let iconSHA: String?
        let dark: Bool
        let ink: Color
    }
    private struct Activity: Equatable { let identity: Identity; let allowed: Bool }
    private struct Preparation {
        let identity: Identity
        let scene: InlineLiveTextScene<InlineEmptyAssetGeometryProvider>
        let viewport: InlineRenderViewport
        let dust: DustConfiguration
    }
    private enum Failure: Error { case presentationTimedOut }
    private var identity: Identity {
        .init(campaign: context.card.id, story: story, iconSHA: context.card.icon?.sha256,
              dark: colorScheme == .dark, ink: context.ink)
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
                                      ink: context.ink, surface: context.surface, inset: start)
                caption(story.setup, width: width - start - 108)
                    .offset(x: start - CGFloat(5 * ease(0.24, 0.31)), y: top)
                    .opacity(1 - ease(0.24, 0.31))
                caption(story.payoff, width: width - start - 78 - context.contentInsets.trailing)
                    .offset(x: start + 78 + CGFloat(6 * (1 - ease(0.30, 0.38))), y: top)
                    .opacity(ease(0.30, 0.38) * (1 - ease(0.66, 0.73)))
                caption(story.source, width: width - start - 32 - context.contentInsets.trailing)
                    .offset(x: start + 32, y: top)
                    .opacity(ease(0.71, 0.80))
                if let icon = context.icon {
                    icon.resizable().scaledToFit()
                        .frame(width: 24, height: 24)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                        .offset(x: start, y: top + 8)
                        .opacity(ease(0.86, 1))
                }
                if let prepared, prepared.identity == key, effectiveProgress < 0.35, !failed, allowed {
                    accent(prepared, key: key)
                        .frame(width: 44, height: 44)
                        .offset(x: width - 76, y: top - 1)
                        .opacity(1 - ease(0.27, 0.35))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped().allowsHitTesting(false).accessibilityHidden(true)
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

    private func caption(_ text: String, width: CGFloat) -> some View {
        Text(verbatim: text)
            .font(context.body).foregroundStyle(context.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: max(1, width), alignment: .leading)
            .background(context.surface.opacity(0.96))
    }

    private func accent(_ prepared: Preparation, key: Identity) -> some View {
        let dustProgress = CGFloat(min(1, max(0, (progress - 0.18) / 0.15)))
        return LiveTextWritingDustRenderer(
            content: prepared.scene.swiftUIContent, livePhase: writing,
            sourcePhase: .complete, viewport: prepared.viewport,
            configuration: InlineWritingConfiguration(effect: .chalk(.default), color: nil),
            terminal: .init(progress: dustProgress, configuration: prepared.dust),
            terminalBlendMode: .overlay(liveOpacity: presented ? 1 - Double(dustProgress) : 1,
                                        dustOpacity: progress >= 0.18 ? 1 : 0),
            sourceScale: min(displayScale, 2), sourceDebounce: .zero, sourceIdentity: AnyHashable(key),
            onSourceFailure: {
                fail(NSError(domain: "MoPromoStory.Source", code: 1,
                             userInfo: [NSLocalizedDescriptionKey: $0]), key)
            },
            onDustFailure: { fail($0, key) },
            onDustPresented: {
                guard activeKey == key, allowed, progress < 1, !presented, !failed else { return }
                presented = true; onEvent(context.card, .dustPresented)
            })
    }

    private func prepare(_ key: Identity) throws -> Preparation {
        let face = PromotionAccentFace()
        let text = story.motif == .speakingUp ? "!" : "?"
        let atom = try InlineTextAtom(id: "promotion-story-accent", text: text,
            style: InlineTextStyle(font: FontDescriptor(postScriptName: "Helvetica", pointSize: 28),
                                   revealMode: .handwriting(faceID: face.id)))
        let scene = try InlineLiveTextScene(
            document: InlineDocument(atoms: [.text(atom)]), assets: InlineEmptyAssetGeometryProvider(),
            configuration: InlineLiveTextLayoutConfiguration(width: 44,
                magazineStyle: InlineMagazineStyle(mediaGap: 0, minimumTextWidth: 44)),
            preparation: InlinePreparation(writingFaceStore: InlineWritingFaceStore(faces: [face])),
            foregroundColor: context.ink)
        return try Preparation(identity: key, scene: scene,
            viewport: InlineRenderViewport(x: -8, y: -2, width: 44, height: 44),
            dust: DustConfiguration(direction: .init(dx: 1, dy: -0.3), distance: 12,
                                    particleSize: 1.2, maximumParticleCount: 192))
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
            progress = 0; writing = .zero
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
                if progress >= 0.18 && !presented {
                    wait += seconds
                    if wait > 0.8 { throw Failure.presentationTimedOut }
                } else { elapsed += min(seconds, 0.05) }
                progress = min(1, elapsed / 6)
                writing = try InlineRenderRevealPhase(min(1, progress / 0.16))
                if progress >= 0.80 { stage(.resolution) }
                else if progress >= 0.39 { stage(.payoff) }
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
