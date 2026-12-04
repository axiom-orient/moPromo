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
struct PromotionLiveTextIcon: View {
    let context: PromotionIconRenderer.Context
    let preset: PromotionMotionPreset
    let isEnabled: Bool
    let onEvent: (PromotionCard, PromotionMotionEvent) -> Void
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme
    @State private var visible = false
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var prepared: Preparation?
    @State private var played: VisualIdentity?
    @State private var progress: Double = 1
    @State private var writingPhase = InlineRenderRevealPhase.complete
    @State private var dustPresented = false
    @State private var failed = false

    private struct VisualIdentity: Hashable {
        let campaign: String
        let title: String
        let description: String
        let iconSHA: String?
        let size: CGFloat
        let preset: PromotionMotionPreset
        let dark: Bool
        let ink: Color
    }
    private struct Activity: Equatable {
        let identity: VisualIdentity
        let allowed: Bool
    }
    private struct Preparation {
        let identity: VisualIdentity
        let scene: InlineLiveTextScene<InlineEmptyAssetGeometryProvider>
        let viewport: InlineRenderViewport
        let dust: DustConfiguration
    }
    private enum Failure: Error { case dustPresentationTimedOut }

    private var identity: VisualIdentity {
        .init(campaign: context.card.id, title: context.card.title,
              description: context.card.description, iconSHA: context.card.icon?.sha256,
              size: context.size, preset: preset, dark: colorScheme == .dark, ink: context.ink)
    }
    private var allowed: Bool {
        isEnabled && visible && scenePhase == .active && !reduceMotion && !lowPower && !context.isPressed
    }
    private var dustProgress: CGFloat { CGFloat(min(1, max(0, (progress - 0.34) / 0.34))) }
    private var settling: Double { min(1, max(0, (progress - 0.86) / 0.14)) }

    var body: some View {
        let key = identity
        ZStack {
            context.image.resizable().scaledToFit()
                .opacity(progress < 1 && !failed && allowed ? 0.16 + 0.84 * settling : 1)
            if let prepared, prepared.identity == key, progress < 1, !failed, allowed {
                LiveTextWritingDustRenderer(
                    content: prepared.scene.swiftUIContent,
                    livePhase: writingPhase,
                    sourcePhase: .complete,
                    viewport: prepared.viewport,
                    configuration: InlineWritingConfiguration(effect: .chalk(.default), color: nil),
                    terminal: .init(progress: dustProgress, configuration: prepared.dust),
                    terminalBlendMode: .overlay(
                        liveOpacity: dustPresented ? 1 - Double(dustProgress) : 1,
                        dustOpacity: progress >= 0.34 ? 1 : 0),
                    sourceScale: min(displayScale, 2), sourceDebounce: .zero,
                    sourceIdentity: AnyHashable(key),
                    onSourceFailure: { message in
                        fail(NSError(domain: "MoPromoLiveText.Source", code: 1,
                                     userInfo: [NSLocalizedDescriptionKey: message]), key: key)
                    },
                    onDustFailure: { fail($0, key: key) },
                    onDustPresented: {
                        guard identity == key, allowed, progress < 1, !dustPresented, !failed else { return }
                        dustPresented = true
                        onEvent(context.card, .dustPresented)
                    })
                .frame(width: context.size, height: context.size).opacity(1 - settling)
                if preset == .gather { gatheringPaper.opacity(1 - settling) }
                if preset == .speech { speakingMark.opacity(1 - settling) }
                if preset == .writing {
                    Image(systemName: "pencil.line")
                        .font(.system(size: context.size * 0.5)).foregroundStyle(context.ink)
                        .opacity(progress > 0.68 ? (1 - settling) : 0)
                }
            }
        }
        .frame(width: context.size, height: context.size)
        .clipped().allowsHitTesting(false).accessibilityHidden(true)
        .background {
            GeometryReader { geometry in
                PromotionMotionVisibility(globalFrame: geometry.frame(in: .global)) { visible = $0 }
            }
            .allowsHitTesting(false)
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .task(id: Activity(identity: key, allowed: allowed)) { await play(key: key) }
    }

    private var gatheringPaper: some View {
        let p = min(1, max(0, (progress - 0.65) / 0.3))
        return ZStack {
            ForEach(0..<2) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(context.ink.opacity(0.10))
                    .overlay { RoundedRectangle(cornerRadius: 2).stroke(context.ink, lineWidth: 1) }
                    .overlay(alignment: .bottom) {
                        HStack(spacing: 3) {
                            Circle().frame(width: 1.4, height: 1.4)
                            Circle().frame(width: 1.4, height: 1.4)
                        }
                        .foregroundStyle(context.ink).padding(.bottom, 6)
                    }
                    .frame(width: 15, height: 21)
                    .rotationEffect(.degrees(Double(index == 0 ? -18 : 16) * (1 - p)))
                    .offset(x: CGFloat(index == 0 ? -14 : 14) * (1 - p), y: CGFloat(10 - 12 * p))
                    .opacity(progress > 0.65 ? 1 : 0)
            }
        }
    }

    private var speakingMark: some View {
        Image(systemName: "bubble.left.fill")
            .font(.system(size: context.size * 0.45))
            .foregroundStyle(context.ink)
            .opacity(progress > 0.68 ? min(1, (progress - 0.68) / 0.2) : 0)
            .offset(y: -context.size * 0.1)
    }

    private func prepare(key: VisualIdentity) throws -> Preparation {
        let face = PromotionAccentFace()
        let glyph = preset == .speech ? "!" : "?"
        let atom = try InlineTextAtom(id: "promotion-motion-accent", text: glyph,
            style: InlineTextStyle(font: FontDescriptor(postScriptName: "Helvetica", pointSize: context.size * 0.64),
                                   revealMode: .handwriting(faceID: face.id)))
        let scene = try InlineLiveTextScene(
            document: InlineDocument(atoms: [.text(atom)]), assets: InlineEmptyAssetGeometryProvider(),
            configuration: InlineLiveTextLayoutConfiguration(width: context.size,
                magazineStyle: InlineMagazineStyle(mediaGap: 0, minimumTextWidth: context.size)),
            preparation: InlinePreparation(writingFaceStore: InlineWritingFaceStore(faces: [face])),
            foregroundColor: context.ink)
        return try Preparation(identity: key, scene: scene,
            viewport: InlineRenderViewport(x: -context.size * 0.25, y: -context.size * 0.08,
                                           width: context.size, height: context.size),
            dust: DustConfiguration(direction: .init(dx: 1, dy: -0.4), distance: 10,
                                    particleSize: 1.1, maximumParticleCount: 256))
    }

    private func play(key: VisualIdentity) async {
        guard allowed else {
            progress = 1
            if !isEnabled || reduceMotion || lowPower { onEvent(context.card, .skipped) }
            return
        }
        guard played != key else { progress = 1; return }
        played = key
        failed = false
        dustPresented = false
        do {
            prepared = try prepare(key: key)
            onEvent(context.card, .prepared)
            try Task.checkCancellation()
            guard identity == key, allowed else { return }
            progress = 0
            writingPhase = .zero
            onEvent(context.card, .started)
            let clock = ContinuousClock()
            var last = clock.now
            var elapsed: Double = 0
            var wait: Double = 0
            while elapsed < 1.4 {
                try await clock.sleep(for: .milliseconds(16))
                try Task.checkCancellation()
                guard identity == key, allowed, !failed else { return }
                let now = clock.now
                let delta = last.duration(to: now).components
                let seconds = Double(delta.seconds) + Double(delta.attoseconds) / 1e18
                last = now
                if progress >= 0.34 && !dustPresented {
                    wait += seconds
                    if wait > 0.8 { throw Failure.dustPresentationTimedOut }
                } else {
                    elapsed += min(seconds, 0.05)
                }
                progress = min(1, elapsed / 1.4)
                writingPhase = try InlineRenderRevealPhase(min(1, progress / 0.34))
            }
            progress = 1
            onEvent(context.card, .completed)
        } catch is CancellationError {
            progress = 1
        } catch {
            fail(error, key: key)
        }
    }

    private func fail(_ error: any Error, key: VisualIdentity) {
        guard identity == key, !failed else { return }
        failed = true
        progress = 1
        context.reportFailure(error)
        onEvent(context.card, .failed)
    }
}
#endif
