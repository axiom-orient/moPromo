# MoPromo

One small native ad card, supplied by a public HTTPS JSON catalog. Promote your own apps or approved partners with a web, Universal Link or App Store destination. No advertising network SDK, account, device identifier or impression collection is included. Interaction events are opt-in and are not sent by default.

Swift 6 · iOS 17+ · macOS 14+. The optional motion product uses pinned LiveText packages; the static products do not link that renderer.

## Add the package

```swift
.package(
    url: "https://github.com/axiom-orient/moPromo.git",
    exact: "0.8.1"
)
```

Link these products in the UI/composition target for the example below:

```swift
.product(name: "MoPromo", package: "mopromo"),
.product(name: "MoPromoRemote", package: "mopromo"),
.product(name: "MoPromoUI", package: "mopromo")
```

Keep only the Foundation-only `MoPromo` product in a domain target that needs catalog values. `MoPromoExamples` is optional branded preview material; it is not required for production.

For source-bound full-banner stories with independent illustrated dialogue and a text-only closing, length-aware still reading windows, caption ink reveal and actual text dust, or semantic writing/dust inside an icon, link the optional `MoPromoLiveText` product and supply its creative or icon renderer. Copy and destination actions stay available throughout playback. See [motion, lifetime and qualification](docs/MOTION.md). LiveText retains its separate copyright and use conditions.

## Receive and show one card

Choose a catalog you operate or trust. The v3 operator approves the advertised titles, copy and HTTPS destinations. Set its URL and the host app's public ID once:

```swift
import Foundation
import MoPromoRemote

let promotion = try PromotionConfiguration(
    catalogURL: URL(string: "https://promotions.example.net/v3/campaigns.json")!,
    host: "notes"
)
```

The example hostname is reserved for documentation. Replace it with your approved deployed URL.

Wrap the existing screen container. Insert the optional advertisement only when it exists:

```swift
import MoPromo
import MoPromoRemote
import MoPromoUI
import SwiftUI

struct HomeScreen: View {
    let promotion: PromotionConfiguration
    let showAdInformation: (PromotionCard) -> Void
    let recordFailure: (any Error) -> Void

    var body: some View {
        PromotionPlacement(
            configuration: promotion,
            placement: .home,
            about: showAdInformation,
            onFailure: recordFailure
        ) { advertisement in
            ScrollView {
                VStack(spacing: 16) {
                    Text("Your existing screen content")
                    if let advertisement { advertisement }
                }
                .padding()
            }
        }
    }
}
```

The callbacks connect to the app's existing ad information/reporting flow and internal diagnostics. Provide useful ad information and a working report action before enabling production ads. The information flow must explain that selection uses the host app, catalog order and schedule, without personal targeting.

`PromotionPlacement` accepts a finite local `placement` (`.home`, `.settings`, `.inline`, `.other`) and an optional no-op `onEvent` callback. Events describe explicit clicks, OS open outcomes and information requests for the exact displayed card. They do not include the destination URL or measure impressions, visits, installs or sales. See [optional event metrics](docs/ANALYTICS.md).

`PromotionPlacement` owns transient ad retrieval, the feed lease and optional icon loading. The compatible default `.device` mode uses an intended five-minute lease; opt-in `.server` mode uses the origin's bounded monotonic lease (60seconds on the canonical service). It shows only one eligible card, excludes the host app, rotates distinct targets once per UTC minute and opens the exact displayed HTTPS destination with the system `openURL` action. A failed open is reported through `onFailure`.

No loading placeholder, empty ad row, retry button or additional ad screen is created. The wrapper remains the same when a card appears or disappears. Wrap the whole `List` or `ScrollView`; putting the placement inside a permanent row can preserve the row's height even when no ad exists.

Use `isEnabled: false` while the host screen is covered, editing, generating or saving. Inactive scenes do not display or fetch ads. A successful live feed is renewed when its lease expires; a failed fetch is reported and is not automatically retried. Re-enabling the placement, changing its configuration or re-entering an active scene starts a new request. Expired catalogs remain hidden until another such request. No disk cache or background refresh is added.

The placement reuses successfully verified image bytes while its active display context remains alive. The memory-only LRU holds at most 4 MiB / 16 entries, keyed by catalog endpoint, asset path, digest and image role. MIME/hash/image validation must succeed before bytes are retained; failures are not cached or retried. Downloads remain owned by their existing SwiftUI view tasks, preserving cancellation. Disabling, changing context, leaving the screen or failing the feed clears this cache. Cached bytes never authorize an expired advertisement.

The default `.standard` style uses system colors and fonts. Pass your `PromotionCardView.Style` to keep the card consistent with your design system. Korean language identifiers such as `ko-KR` and `ko_KR` select Korean copy; other catalog languages use English. Card controls also support Japanese.

The existing `isEnabled` input also accepts the host's app-wide advertising policy:
`isEnabled: appAllowsAdvertising && placementIsEligible`. A false input suppresses
retrieval and the optional row; a true input never overrides a disabled catalog or
an expired campaign. Keep build settings, activated remote flags and any verified
ad-free entitlement in their existing app owner. No second SDK switch, Firebase
dependency, account store or user-facing settings screen is needed for this gate.
See [one advertising authority](docs/TIME_AUTHORITY.md#one-advertising-authority).

## Change ads on the server

Version0.3.4 adds the opt-in server-time policy described in [TIME_AUTHORITY](docs/TIME_AUTHORITY.md).
Use `clockPolicy: .server` only after the selected origin supports the request-bound
time headers. The existing `.device` default remains source-compatible and does
not acquire this protection automatically. Ordinary static hosting continues to
use `.device`; it must not be presented as a server-time origin.

Edit the v3 JSON to change titles, descriptions, HTTPS destinations, schedules, order or the global `enabled` switch. This does not require a client release while the schema remains compatible. Review every new destination and creative before publishing it.

- [Catalog contract and v2 compatibility](docs/CATALOG.md)
- [v3 schema](Schemas/catalog-v3.schema.json), [disabled catalog](Hosting/public/v3/campaigns.json), [future-dated example](Hosting/public/v3/catalog.example.json)
- [Cloudflare primary template and Firebase alternative](docs/HOSTING.md)
- [Research and adoption decisions](docs/RESEARCH.md)
- [Renewal changes and verification scope](docs/RENEWAL.md)

Cloudflare Workers Static Assets can serve the JSON and optional images without a Worker script or database. Firebase Hosting can serve the same files. Neither requires a provider SDK in the app. These are source templates; no account, billing, domain, DNS or deployment is configured by adding this package.

## Native layouts and schema 4

The creative is one accessible button, including its whitespace. The information/report button is a separate sibling. Compact, editorial and visual compositions use the same app-provided fonts/colors. Visual artwork is optional; an image failure preserves the exact text campaign and reports the omitted image.

Use a `/v4/campaigns.json` endpoint for up to 128 campaigns (128 KiB), optional Japanese copy, `layout` and `artwork`. Artwork is verified static PNG/JPEG, up to 512 KiB and 1600 pixels per side. Icons keep their original 96 KiB / 256-pixel limits. Existing v2/v3 catalogs and source APIs continue to work. Never replace a legacy endpoint with a v4 payload or exceed 12 campaigns there.

## Existing v2 integrations

The existing `PromotionTarget`, `PromotionFeedClient`, `PromotionTimeline`, `PromotionCardView` and `PromotionCard.read` APIs remain available. The v2 path still takes an app-owned registry; remote title and destination fields never override it. A locally approved `PromotionDestination` can now supply a web link as well as the existing numeric App Store ID.

`PromotionPlacement` explicitly requires v3 or v4. A v2 response is reported as an unsupported schema; it is never silently treated as an operator-approved catalog or merged with local approvals. Preserve existing endpoints and use a separate URL when opting in to another schema.

For custom state ownership, use `PromotionFeedClient.fetch()` and `feed.rotation(host:language:)` for v3, or `feed.rotation(host:targets:language:)` for v2. `PromotionTimeline` and `PromotionCardView` remain presentation-only alternatives to the ready-made connection.

## Boundaries and privacy

Catalog and image requests contain no app/user IDs, locale, authentication, cookies, records, receipts or telemetry. The selected HTTPS/CDN origin still receives normal connection metadata, including IP addresses. The destination website or store has its own privacy behavior after the person opens it; the SDK does not guarantee that site's analytics policy.

Transport rejects redirects. Catalog limits are 32 KiB for v2/v3 and 128 KiB for v4. Optional icons use the catalog origin and the existing `/v2/assets/<sha256>.png` or `.jpg` path, at most 96 KiB. Bytes must match the digest and decode as one static PNG/JPEG frame up to 256×256 pixels. Invalid artwork is reported and omitted; the same valid text card remains. A verified image never extends an expired card's lease.

Your app owns its Store, navigation, consent, reporting, design tokens and persistence. The package cannot alter application data, IDs, receipts, generation recovery or automatic sharing.

The optional browser integration is documented in [Web/README.md](Web/README.md); it is separate from the native event contract.

## License and status

Library code is MIT; see [LICENSE](LICENSE). Optional app icons and brand names are excluded; see [NOTICE](NOTICE.md).

Published version0.8.1 includes operator-selected poster/writing/scene formats and the canonical LiveText writing adapter. It retains the existing pressed-card/destination protection. Real iPhone15 capture qualification and its limits are recorded in [MOTION](docs/MOTION.md); earlier package and interaction checks remain in [RENEWAL](docs/RENEWAL.md). Each host app owns its integration and production acceptance.

### 운영 요약

v3/v4는 승인한 서버 URL과 현재 앱 ID만 설정합니다. 광고명·문구·목적지·일정은 서버에서 바꾸고, 앱에는 카드 한 장만 표시합니다. 자기 앱과 만료 광고는 제외하며 광고가 없으면 행과 여백도 만들지 않습니다. 기존 v2 로컬 승인과 앱 데이터·ID·receipt·자동 공유는 그대로 보존합니다.

## Operator-selected creative presets

Optional v4 `creative` metadata selects `poster` (one headline), `writing` (the
canonical LiveText pen renderer) or `scene` (illustrated dialogue and DustKit).
Use the existing `PromotionStories.renderer` to consume it. Older ads preserve
their existing renderer and all open/info/history contracts. The operator's
2–3 featured options never overwrite a saved stable preset ID. See the
[motion contract](docs/MOTION.md#creator-presets--080) and
[creative wire format](docs/CATALOG.md#optional-creative-presets).

### Connect the operator presets

Link `.product(name: "MoPromoLiveText", package: "mopromo")` in the UI target
and import `MoPromoLiveText`. Keep the existing `promotion` configuration,
visibility gate, style, information/report and error callbacks. Its approved URL
must serve v4 to use operator-authored creative metadata. In the earlier
`HomeScreen` body, the placement becomes:

```swift
PromotionPlacement(
    configuration: promotion,
    placement: .home,
    layoutPolicy: .compact,
    creativeRenderer: PromotionStories.renderer(story: { _, _ in nil }),
    about: showAdInformation,
    onFailure: recordFailure
) { advertisement in
    VStack(spacing: 16) {
        Text("Your existing screen content")
        if let advertisement { advertisement }
    }
    .padding()
}
```

The nil closure means older advertisements keep the original static catalog
composition. If your app already supplies source-bound stories, retain that
closure instead. The operator's selected preset comes from `card.creative`;
no consumer picker, local preset copy or second selection engine is needed.

The [disabled v4 example](Hosting/public/v4/catalog.example.json) contains all
three formats with reserved URLs and future dates. It is documentation, not a
live campaign. The schema now requires scene motifs and both dialogue roles
in every supplied language, matching the existing runtime requirement.

The SDK adapter's MIT license and LiveText ownership are separate. This update
does not change LiveText rights or establish new permission terms.
