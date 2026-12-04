# Optional native promotion motion

`MoPromoUI` remains static by default. The optional `MoPromoLiveText` product
provides both the existing icon adapter and a full-creative native story renderer.
It pins LiveText source `ff4a269047355ec926a06aad7e166ed5f1915659`, matching Sumday's
existing resolved source; it does not copy/relicense the LiveText engine.

## Full creative — 0.6.0

`PromotionPlacement.creativeRenderer` accepts a passive presentation renderer for
the whole card. The SDK continues to own the immutable card, main open button,
information/report button, full accessibility label and disclosure/product header.
The renderer cannot replace the destination, emit clicks, cover the information
action or create a second ad selection/transport owner.

`PromotionStories.renderer(story:onEvent:onStage:)` provides a six-second sequence
of setup, payoff and resolution. It separates a68pt clipped prop lane from a fixed reading lane, fades between
setup/payoff captions and then leaves the original
complete copy and verified icon. The accent uses semantic LiveText strokes and
actual Metal Dust; the complete creative is not a video or GIF.

The consumer selects a finite motif (`paperReunion`, `pageAssembly`, `speakingUp`).
`PromotionStory(copy:breakAfter:motif:)` splits the actual published copy at the
specified separator and retains the exact source. A different source is rejected
by renderer admission. Customer app IDs, slogans and destinations are not stored
in the SDK. No server/CMS schema change or new publication is required.

The story uses an88pt card with a reserved header/information zone. Widths below
320pt, larger Dynamic Type, unsupported locales or absent valid stories retain
the original untruncated catalog composition. Reduce Motion, low power, an
inactive/hidden scene and a press preserve the full static message without
pretending the interrupted animation completed. Playback happens once per actual
creative/view lifetime; lease renewal alone does not replay it. There is no
background playback, permanent playback registry or per-frame I/O.

Actual iPhone15/iOS27.2.1 captures verified setup/payoff/resolution, actual Metal,
341×88pt bounds and normal original-store restoration. The first design's overlap
and heavy background were rejected. The final grid separates decoration from copy,
removes the caption patches/wave and uses fade-through transitions. Final
StoryGridCapture.xcresult:1/1 PASS, capture-only, no repeated outgoing click.
The earlier full flow opened info and Safari, then failed its test-only assumption
that DayPage already exposed an App Store CTA. Readback confirmed the correct
DayPage introduction and “공개 설치 준비 중”. This site state is preserved; no false
Store/install success is claimed. Earlier failed/zero-test evidence is retained.
Quantitative hitch/energy, system setting toggles and macOS runtime are NOT_RUN.
No QuickTime, auth/purchase/recovery/deletion or app release was performed.

References used for the revision: Apple HIG layout/typography, Material fade-through,
Airbnb Lottie reduced-motion handling and Google's six-second storytelling guidance.
These informed the design; they do not certify taste or performance.

## Consumer API

Import `MoPromoLiveText` and pass `PromotionLiveText.iconRenderer(isEnabled:preset:onEvent:)`
to `PromotionPlacement.iconRenderer`. The consumer selects `.gather`, `.writing`
or `.speech` for its own approved advertisements; returning nil keeps the icon
static. There are no customer app IDs or advertising copy in the package.

`PromotionPlacement.layoutPolicy` defaults to `.catalog`. `.compact` uses the
existing compact composition independently of the campaign's larger editorial or
visual layout. The original immutable card is still used for admission/open/info
and metrics. All previous initializers remain source-compatible through defaults.

```swift
PromotionPlacement(configuration: configuration, style: style,
    layoutPolicy: .compact,
    iconRenderer: PromotionLiveText.iconRenderer(preset: chooseApprovedScene),
    about: showInformation, onFailure: reportFailure) { advertisement in
    advertisement
}
```

The current v4 catalog, campaigns, hashes, assets, schedules and history remain
under their original owners. The renderer downloads no executable scene or extra
asset and makes no AI, microphone, install-probe or analytics request. Publishing
copy alone cannot enable motion in an older installed app.

## Icon adapter scene and lifetime

The ordinary copy, product name, disclosure and destination action are available
from the first frame. Only the existing icon's local visual changes: a small glyph
is written by `LiveTextWritingDustRenderer`, dispersed by actual DustKit, followed
by gathered paper props or a speaking mark. The complete verified brand icon
remains the final/static state. The gentle1.4-second timeline is a design value,
not a measured optimal duration or FPS claim.

Preparation is keyed by actual visual content/size/style rather than catalog
renewal. A stable visible creative attempts playback once. A press, scroll exit,
background transition, Reduce Motion or Low Power mode cancels the visual work;
it never opens, re-admits or changes an advertisement. Static rendering and the
same open/info actions remain. Decorative layers have no hit testing and no
independent accessibility nodes. The original complete label remains authoritative.

The viewport probe observes geometry and clips against the actual UIWindow and
clipping ancestors. It uses no polling/display link. GPU/update work is admitted
only while at least70% of the icon is visible in an active scene, with neither
Reduce Motion nor Low Power enabled. Existing layout is not replaced with a
full-screen/large-parallax animation. iOS17 and later uses the native adapter;
macOS keeps the valid static icon without claiming native Dust support.

## Rendering failure and instrumentation

The selected static creative remains valid if its optional effect cannot render.
Preparation, snapshot, Metal and bounded presentation timeout failures call the
original failure callback; there is no silent success or automatic retry. The
optional `onEvent` reports fixed local milestones (`prepared`, `started`,
`dustPresented`, `completed`, `skipped`, `failed`) only to the supplied observer.
These are rendering observations, not ad clicks or OS-open receipts. Existing
`ad_click/ad_open/ad_info` meanings and consent gates are unchanged.

Dust uses a256-particle cap in the small icon, source scale at most2 and10pt
travel, clipped to the existing icon bounds. Its canonical terminal source is
prepared once per visual revision. No per-frame rasterization, server request,
permanent playback store or second app Store is introduced.

## Sumday size and qualification boundary

Existing iPhone15 evidence places Caseboard at341×88pt, icon42×42, body232.3×38
and information target44×44 in a393×852 viewport. Sumday uses the existing26pt
outer inset,12pt compact inset and unchanged semantic fonts. It opts only the main
placement into compact motion. The timeline keeps its previous composition.
88pt is the compact minimum, not permission to clip longer localized text or
force every supported Dynamic Type size into two lines.

Sumday's opt-in Debug qualification uses its existing UUID-isolated promotion
store, actual live catalog/assets and the real renderer. A393pt qualification
container tests the341pt banner on the one approved larger simulator. It requires
actual Metal `dustPresented`, completion,341×88 bounds,44pt info independence
and host-disabled static rendering. System Reduce Motion and Low Power gates are
present in source; those system settings were not toggled during qualification.
This is not evidence of physical iPhone
frame quality; native performance/energy claims require their own real measurement.
No auth, purchase, recovery, deletion or app release is part of this qualification.

## Native qualification — 2026-12-04

Sumday's remote SDK source `4de0237bcf096ca7e89f294ad7f29769c11171bd` compiled
and ran on the existing iOS26.5 iPhone17 Pro Max simulator. The one bounded UI
case passed: semantic writing preparation/start, actual Metal `dustPresented`,
completion,341×88pt card,42×42pt icon, two-line copy,44×44pt information action,
information open/outside-dismiss, and a relaunch with host motion disabled that
reported `skipped` without `started` or `dustPresented`. It used the live catalog
and verified artwork in an existing UUID-isolated test-store path.
The current `MoPromoLiveText` target also passed the host's scoped macOS SwiftPM
compile; macOS static behavior was not exercised interactively.

The original preparation failure was the pinned layout's default72pt magazine
minimum in a42pt icon. The adapter now supplies `mediaGap:0` and the actual icon
size as `minimumTextWidth`. No LiveText engine source was changed. Earlier raw
failures remain preserved; a system popover's outside-dismiss fixed the later
test-only cancel-button selector failure. The final result is
`MotionFinal.xcresult` under the host's preserved `sumday-ad-native-motion-20261204`
artifacts, with unmodified PNGs, trace, geometry and previous recording frames.

The qualification did not repeat outgoing URL, auth, purchase, recovery or deletion
paths. Destination selection and click event code are unchanged; previous verified
opening evidence remains separate. Physical iPhone playback, frame rate, energy,
scroll interruption and each preset's live playback were not measured by this case.

## Sources

[Apple Motion](https://developer.apple.com/design/human-interface-guidelines/motion),
[Reduce Motion](https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityreducemotion).
LiveText's copyright/use conditions remain separate from the SDK adapter license.
