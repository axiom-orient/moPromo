# Optional native promotion motion

`MoPromoUI` remains static by default. The optional `MoPromoLiveText` product
provides both the existing icon adapter and a full-creative native story renderer.
It pins LiveText source `ff4a269047355ec926a06aad7e166ed5f1915659`, matching Sumday's
existing resolved source; it does not copy/relicense the LiveText engine.

## Full creative — 0.7.0

`PromotionPlacement.creativeRenderer` is a passive full-banner presentation hook.
The SDK still owns immutable card admission, open/info/report, header/disclosure,
full source accessibility and lifecycle/expiry. The renderer adds no second ad
selection, transport, permanent state or automatic click owner.

### Copy roles

The explicit `PromotionStory(source:setup:payoff:closing:motif:)` separates:

- `source`: exact reviewed catalog description, preserved for admission, static
  fallback and the existing full accessibility label (at most60 characters).
- `setup` / `payoff`: short illustrated dialogue (at most28 characters each).
- `closing`: independent text-only headline (at most24 characters). Repeating
  source/setup/payoff after case/punctuation normalization is rejected.

Each input is nonblank bounded plain text; the explicit initializer rejects control
and format scalars and external whitespace. Bind the script to the exact reviewed
source rather than only an advertiser ID. If that source changes, return nil and
keep the newly approved catalog composition; do not apply stale local claims.
No customer apps/copy/destinations are embedded in the generic SDK.

```swift
guard card.description == reviewedDescription else { return nil }
return PromotionStory(source: reviewedDescription,
    setup: approvedSetup, payoff: approvedReply, closing: approvedClosing,
    motif: .paperReunion)
```

The existing `init(copy:breakAfter:motif:)` remains source-compatible and retains
its original complete source as closing. Use the explicit initializer to author
different visual/dialogue and text-only concepts. The native caption ink reveal
is not semantic Hangul handwriting; the actual styled setup caption is prepared
once with ImageRenderer and used as the Metal DustKit source. The icon-only
adapter below keeps its existing semantic LiveText engine.

### Fully readable still windows

`PromotionStoryTiming` budgets each illustrated caption as
`max(2.4, Character count / 8 + 0.5)` seconds and the closing as
`max(3, Character count / 8 + 0.5)`. All spaces/punctuation count. These are
conservative design heuristics, not a measured population reading rate or
accessibility certification. Ink reveal, Dust, gaps, prop assembly and text
cross-fades are excluded from those still windows.

The setup reveals over0.45s, then stays still. Its0.4s Dust and0.12s gap precede
the next scene. Payoff text and props settle over0.65s before its still window
starts. Props and text then leave over0.18s, followed by a0.12s gap and0.3s
closing reveal. The distinct closing stays at least its budget before completion,
and persists afterward until the original card/lifecycle changes. There is no
type carousel or replay loop. The same finite illustration remains still while
people read it. The previous global six-second cap and moving tint are removed.

`setup`, `payoff`, `resolution` callbacks mark fully revealed/settled states.
`setupExit` / `payoffExit` mark the ends of the corresponding readable windows;
`complete` follows the closing hold. These are local presentation observations,
not clicks or server receipts. Applications switching exhaustively over the stage
enum must handle the two new exit stages when adopting0.7.0.

### Composition and interruption

At341×88pt the native prop lane is clipped to68×54pt; the illustrated copy lane
is197×54pt. The closing uses the wider281×54pt text-only lane and the consumer's
existing title font. Verified14pt brand icon, advertiser/disclosure and the44pt
information target remain fixed. The existing motifs have separate tray/board,
photo/page and waiting/speaking props. The page motif has no question mark or
character. The256-particle text effect travels8pt within its own clipped reading
plane; no bitmap is prepared per frame.

The original width, Dynamic Type, locale, Reduce Motion, Low Power, active scene,
visibility and press gates remain. An interrupted/skipped/failed story shows the
original full source, not a success/completion or a newly invented fallback.
Expiry or actual campaign replacement can supersede playback; the reading budget
does not extend an ad's authorization. macOS retains static presentation.

### Research and scope

The creator's own [Dolphiners interview](https://business.google.com/kr/think/future-of-marketing/meet-the-leaders-dolphiners-interview/)
informed separate comic premises rather than adding arbitrary weird props.
[Google's short-story challenge](https://agency.googleblog.com/2018/01/storytelling-in-six-seconds.html)
shows how one premise can vary across themes; its six-second video format is not
our reading-time requirement. [NN/G carousel research](https://www.nngroup.com/articles/designing-effective-carousels/)
warns about unread automatic transitions and densely packed small visuals.
[Netflix Korean timing](https://partnerhelp.netflixstudios.com/hc/en-us/articles/216001127-Korean-Timed-Text-Style-Guide)
gives subtitle-specific speed limits; the SDK deliberately uses its own more
conservative character-count hold with additional visual settling. No subtitle,
web/WCAG or native performance certification is claimed. No sound, infinite
flashing or blocking ad countdown is introduced.

## Format-copy qualification — 2026-12-05

The exact authored Foundation value/timing sources passed a native Swift6
contract check: independent closing admission, normalized repetition/control
rejection, existing initializer preservation and length-sensitive settled holds.
This is a source-unit check, not substitute production rendering evidence.

Sumday then built and ran the actual remote SDK against the public catalog on the
existing iOS26.5 iPhone17 Pro Max simulator. FormatCopy.xcresult1/1 passed its
state assertions but was visually rejected: removal of a decorative Color also
removed the ZStack's incidental full-size layout, centering/clipping the lanes.
An explicit top-leading frame fixes the responsible owner. The shortened speech
payoff avoids an orphaned Korean ending. FormatCopyAnchored.xcresult1/1 passed,
and native crops show all three complete illustrations, independent closing
headlines, no caption/prop/info collisions and341×88pt cards. Original normal
store launch was restored at the end. Debug monotonic setup/setupExit,
payoff/payoffExit and resolution/complete timestamps are preserved separately;
these are state-boundary times (with sampling differences), not pixel-present
or comprehension measurements.

The final compatibility-font correction preserves the old body font when the
existing initializer uses source as closing. The actual consumer's scoped iOS
Simulator build of sourcea8a5e43 passed with zero build issues. Its three explicit
scripts select the same title font as the visually qualified acb4635 source.
No additional UI pass was needed for that existing-API branch. The publication
commit afterward changes documentation only. No new physical iPhone inspection,
QuickTime, catalog/history write, auth/purchase/recovery/deletion or app release
was performed. Native FPS/energy, legacy-branch interactive rendering and human
reading/comedy effectiveness remain NOT_RUN/UNVERIFIED.

## Historical capability review — before creator presets

The consumer currently pins the actual [LiveText source](https://github.com/axiom-orient/LiveText/tree/ff4a269047355ec926a06aad7e166ed5f1915659).
Engine capability and the current advertisement adapter must not be conflated:

| Path | Actual renderer |
| --- | --- |
| Sumday paper-gap replies | App-owned prepared content and the canonical `LiveTextWritingRenderer` / `LiveTextWritingDustRenderer` |
| Optional icon effect | Canonical `LiveTextWritingDustRenderer` on a small prepared glyph |
| Current full advertisement story | SwiftUI reveal mask and an actual styled-caption snapshot passed to canonical DustKit; not the LiveText writing renderer |

The pinned engine already offers pen/brush/ink/marker/chalk/knockout/colored-pencil
materials, a renderer-wide ink color, grapheme reveal scheduling and atom-level
expressive motion/stagger. Those are reusable capabilities, not justification to
build another effect engine. The used public text-renderer/configuration path has
one foreground/writing color, not a per-grapheme color map. Custom colored layers
may be composed, but direct per-character color must not be advertised as already
wired into this adapter. Preserve source/grapheme shaping if such an extension is
later justified. Semantic stroke writing, native grapheme reveal and a rectangle
wipe are also different render paths.

**Proposed creator surface, not an implemented0.7.0 preset chooser:** present
2–3 stable-ID choices: **poster** (one line), **writing** (canonical writing),
**scene** (illustrated comic). The CMS, not the consuming diary user or SDK clock,
owns which options are featured and their order. A changed featured list never
silently changes an existing selected preset. The existing console currently has
no such chooser and uses automatic layout; metadata/API names for a future picker
are not a claim of an end-to-end operational feature.

Neutral decision: do not add another effect engine, unrestricted per-letter editor,
AI recommender or second settings registry. First prove one canonical writing
adapter if that creator use case is accepted; then connect the small creator
surface through the existing publication owner. No runtime, schema or deployment
change was made for this review.

## Creator presets — 0.8.0

Optional schema4 `creative` metadata selects a stable `poster`, `writing` or
`scene` ID. `PromotionStories.renderer` consumes it before the existing consumer
script closure. Missing metadata preserves that closure; a missing creative
locale uses the original catalog composition rather than a stale local script or
another language's new caption. Existing catalog descriptions remain unchanged.

- `poster`: the distinct closing headline remains still; `.still` is a display
  observation, not a fabricated animation-completed event.
- `writing`: the actual pinned `LiveTextWritingRenderer`, `InlineLiveTextScene`
  and `.pen(.default)` render the closing in the host ink color. This is the same
  canonical writing renderer used by Sumday paper-gap replies, with an ad-owned
  finite lifetime. There is no copied or second handwriting engine. Native
  shaping and reveal schedules stay in LiveText. A 54pt prepared-height guard
  rejects overflow; failures reach the existing callback and original source.
- `scene`: approved setup, payoff, distinct closing and one existing motif reuse
  the established story/DustKit adapter. Its reveal mask is still distinct from
  the writing preset's LiveText renderer.

The body retains the 281×54pt text lane within the341×88pt card, fixed brand and
44pt information action. Writing lasts at least0.8s or the prepared animation's
longer duration. Only after the ink completes does its `max(3, characters/8+0.5)`
readable hold begin; it then remains still. A skipped/interrupted writing
preset shows its selected closing statically without a completion event; a
preparation/render failure reports the error and shows the original source.
Existing visibility, foreground, Reduce Motion, Low Power and press/expiry rules
remain authoritative.

The existing operator console owns2–3 featured choices/order via
`ADVERTISING_FEATURED_PRESETS`. An existing selected ID excluded from that list
remains visible as the current selection; no catalogue update auto-selects a new
format. Old ads open with no selection and keep their previous expression until
an operator explicitly publishes a new version. The console is a static copy
preview, not a browser simulation of the native LiveText engine. It uses the
existing single publish/receipt/version history flow, with no new wizard or ad
selection engine. v1/v3 omit new metadata; v4 preserves it. No app release is
implied by SDK or operator publication.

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

## Historical full-creative 0.6.1 qualification — 2026-12-05

The three actual Korean Sumday placements were captured separately on Aiden
iPhone15/iOS27.2.1 with the real public catalog and a UUID-isolated existing test
store. Final product source964581b was compiled in the real consumer and
DistinctStoriesRepaired.xcresult passed1/1: all three setups/payoffs/completions,
actual Metal dust presentation,341×88pt cards,393pt portrait viewport and normal
original-store launch at the end. Visual inspection of the native crops confirmed
readable separate captions and props, without the old question mark/character.

The first same-task UI execution also passed its event assertions, but visual
inspection rejected it: the payoff mask followed the caption offset and cut the
words, and the Caseboard captures were landscape. The product fix applies the
mask before positioning. The driver now asserts the portrait width per campaign;
only the affected three-ad capture was rerun. Both raw results are retained.
Static screenshots establish layout and sequence, not continuous fluidity/FPS or
energy. The report GIFs merely join those screenshots. Existing click/information
code and their earlier physical evidence are reused; neither path was repeated.
No catalog/history mutation, QuickTime, auth/purchase/recovery/deletion, app upload,
App Store review or release was performed. macOS runtime and system motion/power
setting toggles were not exercised in this revision.


## Creator qualification — 2026-12-05

Sumday built the remote product source `5dffc61d26a53e384b8572de4c65aecd0df6632a`
with zero build issues on the existing iOS26.5 iPhone17 Pro Max simulator.
The actual production operator published scene/writing/poster metadata; all old
fields and9 history rows were read back intact, with3 additive versions.

Actual341×88pt captures show the scene's separate props/dialogue/closing and the
static poster. The first three-format UI case failed its final seen-count because
the driver opened the menu as writing began: playback was interrupted and did not
invent a second completion. The original recording retains actual partial writing
before that interruption. The driver now observes writing without that extra step.
Only writing was rerun; `CreatorWritingFixed.xcresult` passed1/1 with the unchanged
product source, actual prepared/started/completed, selected remote closing,
0.806s writing,3.005s fully revealed hold and normal original-store launch afterward.
A temporary test-helper optional-type compile error was corrected before this run;
its zero-execution result and the initial failed case remain preserved.

The other two formats' original captures/events are reused, not claimed as a new
all-format passing test. The core contract check verified locale/selected ID,
legacy metadata omission, invalid v4 rejection and original destination. One
focused real workerd/D1 check verified recommendation exclusion preserving the
saved ID, immutable publication replay and original history/Push authority.
The isolated operator UI also kept writing selected when only scene/poster were
featured. These synthetic identities do not establish production authorization;
the real owner UI publication/readback supplies that separate evidence.

Evidence root is the host's preserved `sumday-creator-presets-20261205` directory.
No physical iPhone retest, FPS/energy measurement, auth/IAP/recovery/deletion,
QuickTime, App Store upload/review/release occurred. Native products were compiled
before the documentation-only publication commit; their source tree is identical.

## Physical continuous-motion follow-up — 2026-12-05

The same0.8.0 runtime ran on Aiden iPhone15/iOS27.2.1 using the actual operator
catalog. `Continuous.xcresult` passed1/1, returned to the original store and
retained a203.261667s XCTest recording after the plan's capture-lifetime option
was corrected. Seventeen actual intermediate-writing frames and source video
segments show writing, settled reading, Dust/props/dialogue/closing and automatic
writing→scene→poster replacement. No disruptive text loss, reverse progress,
clipping or text/prop/info overlap was observed in those reviewed segments.
Native GPU FPS/energy and population reading/comedy effectiveness were not measured.

The report provides original-speed4.5s/14s/3.4s/2.9s segments. VFR held frames
were repeated for a compatible web container before exact timeline trimming;
there is no interpolated motion or speed change. The container's60fps is not
a native GPU measurement. Original recording/xcresult and timing/extraction
receipts remain in the host's preserved `sumday-creator-motion-20261205` folder.
No SDK runtime fix, QuickTime, server mutation or App Store release occurred.

The authoring follow-up corrects the install pin to the already published0.8.0,
adds a disabled generic three-format v4 example and enforces scene motif/dialogue
requirements in the public JSON schema. It does not change runtime files or the
owner's LiveText rights. Existing production snapshot12 campaigns and metadata-free
v4 payloads remain schema-valid; incomplete scene inputs are rejected.

## 0.8.1 authoring patch

This patch publishes the corrected installation/integration guidance, disabled
three-preset v4 example and conditional scene schema requirements. Runtime
`Sources`, `Package.swift`, SDK license/notice and the pinned LiveText revision
are identical to0.8.0. The existing real iPhone15 qualification therefore remains
the runtime evidence; no app/device/IAP/auth/recovery/deletion check is repeated.
The focused schema qualification accepts the existing12-campaign production
snapshot, all3 example formats and metadata-free v4, while rejecting missing
scene motif/dialogue, an incomplete second locale and missing closing copy.
LiveText rights and the owner's undecided external permission terms are unchanged.
