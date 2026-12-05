#if os(iOS)
import Foundation
import LiveTextApple
import LiveTextWritingUI
import MoPromo
import MoPromoUI
import SwiftUI
import UIKit

/// The canonical LiveText writer owns shaping, glyph reveal and pen material.
/// This adapter owns only the advertisement's finite foreground playback.
@MainActor
struct PromotionCaptionPresetView: View {
    let context: PromotionCreativeRenderer.Context
    let copy: PromotionCreative.Copy
    let preset: PromotionCreative.Preset
    let isEnabled: Bool
    let onEvent: (PromotionCard, PromotionMotionEvent) -> Void
    let onStage: (PromotionCard, PromotionStoryStage) -> Void
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var scene: InlineLiveTextScene<InlineEmptyAssetGeometryProvider>?
    @State private var phase = InlineRenderRevealPhase.complete
    @State private var played: Identity?
    @State private var active: Identity?
    @State private var failed = false
    private struct Identity: Hashable {
        let preset: PromotionCreative.Preset; let campaign: String; let text: String; let language: String; let width: Double; let ink: Color
    }
    private struct Activity: Equatable { let key: Identity; let allowed: Bool }
    private enum Failure: Error { case captionDoesNotFit }
    private var allowed: Bool {
        isEnabled && visible && scenePhase == .active && !reduceMotion && !lowPower && !context.isPressed
    }
    var body: some View {
        GeometryReader { geometry in
            let width = max(1, geometry.size.width - context.contentInsets.leading - context.contentInsets.trailing)
            let key = Identity(preset: preset, campaign: context.card.id, text: copy.closing, language: context.language,
                               width: width, ink: context.ink)
            Group {
                if preset == .writing, let scene, !failed {
                    LiveTextWritingRenderer(content: scene.swiftUIContent,
                        phase: allowed ? phase : .complete, viewport: scene.viewport,
                        configuration: InlineWritingConfiguration(effect: .pen(.default), color: nil))
                        .frame(width: scene.viewport.width, height: scene.viewport.height, alignment: .topLeading)
                } else {
                    Text(verbatim: failed ? context.card.description : copy.closing)
                        .font(failed ? context.body : context.title.weight(.bold))
                        .foregroundStyle(context.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(width: width, height: 54, alignment: .leading)
            .clipped().offset(x: context.contentInsets.leading, y: context.contentInsets.top)
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
            .allowsHitTesting(false).accessibilityHidden(true)
            .background { PromotionMotionVisibility(globalFrame: geometry.frame(in: .global)) { visible = $0 } }
            .task(id: Activity(key: key, allowed: allowed)) { await play(key) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onDisappear { active = nil }
    }
    private func play(_ key: Identity) async {
        active = key
        guard preset == .writing else { onStage(context.card, .still); return }
        guard allowed else { phase = .complete; onStage(context.card, .still); return }
        guard played != key else { phase = .complete; return }
        played = key; failed = false
        do {
            let fontName = context.language == "ko" ? "AppleSDGothicNeo-Medium" :
                context.language == "ja" ? "HiraginoSans-W6" : "HelveticaNeue-Medium"
            let atom = try InlineTextAtom(id: "promotion-writing", text: key.text,
                style: InlineTextStyle(font: FontDescriptor(postScriptName: fontName,
                    pointSize: Double(UIFont.preferredFont(forTextStyle: .headline).pointSize)), revealMode: .native))
            let prepared = try InlineLiveTextScene(document: InlineDocument(atoms: [.text(atom)]),
                assets: InlineEmptyAssetGeometryProvider(),
                configuration: InlineLiveTextLayoutConfiguration(width: key.width,
                    magazineStyle: InlineMagazineStyle(mediaGap: 0, minimumTextWidth: key.width)),
                foregroundColor: context.ink)
            guard prepared.layout.height <= 54 else { throw Failure.captionDoesNotFit }
            try Task.checkCancellation()
            guard active == key, allowed else { return }
            scene = prepared; phase = .zero
            onEvent(context.card, .prepared); onEvent(context.card, .started); onStage(context.card, .setup)
            let clock = ContinuousClock(); var previous = clock.now; var elapsed = 0.0; var settled = false
            let writing = max(0.8, prepared.animationDuration)
            let hold = max(3, Double(key.text.count) / 8 + 0.5)
            while elapsed < writing + hold {
                try await clock.sleep(for: .milliseconds(16)); try Task.checkCancellation()
                guard active == key, allowed else { return }
                let now = clock.now; let delta = previous.duration(to: now).components; previous = now
                elapsed += min(0.05, Double(delta.seconds) + Double(delta.attoseconds) / 1e18)
                phase = try InlineRenderRevealPhase(rawValue: min(1, elapsed / writing))
                if elapsed >= writing, !settled { settled = true; onStage(context.card, .resolution) }
            }
            phase = .complete; onStage(context.card, .complete); onEvent(context.card, .completed)
        } catch is CancellationError {
            if active == key { phase = .complete }
        } catch {
            guard active == key else { return }
            failed = true; phase = .complete; context.reportFailure(error)
            onEvent(context.card, .failed); onStage(context.card, .still)
        }
    }
}
#endif
