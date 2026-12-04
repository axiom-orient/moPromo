# Optional interaction metrics

MoPromo sends no analytics by default. The Foundation event value and the SwiftUI callback do not perform network work. A host may ignore every event or connect `onEvent` to `PromotionMetricsClient` after its own consent admission.

## Native event values

`PromotionEvent` is built from the immutable displayed card, its attached catalog revision, the configured host and a finite placement. Catalog-created cards keep their revision through a press/rotation. Preview and manually constructed cards have no revision and cannot create an event. Campaign and revision values are checked against the same public ID and revision rules as the catalog. Placement is one of `home`, `settings`, `inline` or `other`.

| Name | Result | Meaning |
|---|---|---|
| `ad_click` | `requested` | The person pressed the displayed creative. |
| `ad_open` | `blocked` | Existing lease/approval validation rejected opening the displayed card. |
| `ad_open` | `accepted` | The OS `openURL` completion accepted the open request. This does not prove a visit or app launch. |
| `ad_open` | `failed` | The OS `openURL` completion rejected the request. |
| `ad_info` | `requested` | The person opened the app-provided information/report flow. |

There is no impression event. No event contains a URL, title, description, free-form error, timestamp, visitor or installation identifier. Existing destination validation, displayed-card identity, opening lease and `onFailure` behavior remain separate.

## Explicit remote opt-in

`PromotionMetricsClient` accepts a validated exact HTTPS `PromotionEndpoint` and an explicit `production` or `debug` environment (`production` by default). It stores neither configuration nor consent. `record(_:consent:)` returns `.consentNotGranted` and makes no request when `consent` is false. With consent, it sends one bounded JSON POST to that endpoint and reports success only for HTTP 202 with a bounded JSON object containing exactly `{"accepted":true}`. There is no retry or persistent queue.

The complete wire object has only these fields:

```json
{
  "schemaVersion": 1,
  "name": "ad_open",
  "result": "accepted",
  "campaign": "notes-to-sketch",
  "revision": "catalog-01",
  "host": "notes",
  "target": "sketch",
  "placement": "home",
  "environment": "production"
}
```

The client disables cookies, credential storage and URL caching, rejects redirects, and sends no user, device, URL or content fields. Hosts own durable consent, admission at the start of each send task, transport-failure diagnostics and any endpoint policy. Do not reuse a stale consent value or turn `.accepted` into a visit, installation or revenue claim.

The package includes no collector, database, dashboard or service deployment. The optional dependency-free browser SDK is separately described in [Web/README.md](../Web/README.md) and uses its own wire names.
