# Server-time advertising — 0.3.4

Version0.3.4 adds an explicit `clockPolicy: .server` to managed v3/v4 placements.
The existing default `.device`, v2 registry, catalog schemas, campaign identities,
destinations and application data remain compatible. Consumers opt in through their own pinned remote SDK revision; publishing this
package does not change an already-installed app.

## One advertising authority

The publisher already stores global `enabled` plus an `enabled`, `startsAt` and
`endsAt` for each advertisement. It omits paused advertisers when compiling the
existing v3/v4 public catalog. A full removal publishes a new current snapshot
without erasing immutable history. This needs no second per-campaign wire flag,
new JSON schema, Firebase SDK or client-side database. Keep future schedules in
the feed so the SDK can transition them within a current approval lease.

Display is the intersection of all permissions:

`app allows ads AND placement eligible AND catalog enabled AND approved campaign within its period AND fresh lease`.

The SDK's existing `PromotionPlacement.isEnabled` is the app gate. A disabled
placement supplies nil, cancels its task and clears transient content; it creates
no placeholder. A false app flag can only suppress ads, never authorize an ad
that the publisher disallows. Ad-free entitlements, if a host has them, remain
verified by that host's existing billing owner; this policy adds no product.

For Sumday, `SumdayAdvertisingEnabled` is an explicit Boolean in Info.plist.
Missing/false suppresses both live placements before SDK retrieval. This is a
build configuration and is **not** remotely editable in an already-installed app.
Normal remote stop/start uses the advertising console's existing whole-catalog
switch or per-ad `enabled`, with the SDK enforcing the fetched catalog. Previously
fetched/offline copies cannot learn a new stop instantly; the new finite lease
limits their authority under the documented clock assumptions. Legacy clients
retain their old device-clock semantics until they actually adopt the SDK mode.

Firebase Remote Config is optional additional suppression, not a second campaign
schedule or a replacement for lease expiry. It is not connected by this work.
If cohort/version control later warrants it, the app should read an already
activated Boolean and pass `appAllowsAds && !remoteAdsDisabled && placementEligible`
into the same SDK input. The new parameter `sumday_ads_disabled` would default to
false; only an explicit, successfully activated false removes that additional
restriction after a previous true. On malformed/unavailable updates retain the
last confirmed value, not a fabricated recovery. No cache-age calendar or
advertising network fallback is added. Never change the unrelated release-policy
parameter or connect Firebase to the reusable advertising SDK.

Firebase's default fetch interval is12hours; a real-time listener bypasses that
interval while connected in the foreground, but still requires activation. It
cannot guarantee delivery to an offline/suspended app. Starting the writing UI
must not wait on a Remote Config fetch.

Sources: [Firebase iOS setup](https://firebase.google.com/docs/remote-config/ios/get-started),
[real-time connection and activation](https://firebase.google.com/docs/remote-config/ios/real-time),
[loading strategies](https://firebase.google.com/docs/remote-config/loading),
[Firebase SDK implementation](https://github.com/firebase/firebase-ios-sdk/blob/main/FirebaseRemoteConfig/Sources/FIRRemoteConfig.m),
and [MobileConfig, NSDI2024](https://www.usenix.org/system/files/nsdi24-guo.pdf).
The paper motivates the freshness/startup consistency trade-off; it does not prove
this policy's60second lease or establish Firebase delivery guarantees.

## Authority and display

1. The operator enters the approved interval in a visibly labelled UTC+09:00 editor.
   Canonical catalog timestamps stay whole-second UTC. Start is inclusive; end is exclusive.
2. One HTTPS catalog request includes a random, per-request `X-AppPromotion-Request` nonce.
   It is not an installation ID and is not persisted by the advertising implementation.
3. The origin echoes that nonce and supplies integer epoch milliseconds in
   `X-AppPromotion-Time`, and a finite `X-AppPromotion-Lease-Seconds` (1–300).
   The canonical advertising service supplies 60 seconds. `Cache-Control: no-store`
   is mandatory; a nonzero or malformed `Age` is rejected.
4. The client records send/receive `ContinuousClock` instants. Its initial server-time
   interval runs from one second before the supplied stamp through the stamp plus
   the **full** measured round trip and one second of operational headroom. No symmetric-network assumption
   or zero-error UTC claim is made. That headroom is a policy, not a platform drift bound.
5. Subsequent elapsed time uses `ContinuousClock`; calendar/time-zone changes cannot
   extend the approval. The monotonic deadline starts at request send, not response receipt.
   Catalog expiry and campaign end can shorten it further. Selection requires the
   entire time interval to fit within the campaign and feed approvals.
6. The existing placement schedules the next start, conservative end, rotation or lease
   transition with a continuous-clock sleep. A successful lease may renew. A failed
   request hides the ad, with no stale feed, automatic failure retry or device-clock fallback.
7. Destination opening revalidates the exact pressed creative. A minute rotation does
   not redirect it to another creative; expiry, removal from a newly loaded feed or loss
   of eligibility prevents opening. The information/report action keeps its original identity.

`PromotionFeed.serverCard`, `permitsServerCard` and `serverUpdateDelay` expose the same
authority for a custom UI owner. Calling the legacy `rotation(...).card(at: Date())`
does not provide this clock correction. Ready-made server placement rejects schema2;
it never turns local-registry approval into remote operator approval.

## Limits that must remain visible to operators

- Removal means publishing a new current snapshot without the advertiser. Immutable
  history and prior image bytes remain available for recovery; it is not asset erasure
  or withdrawal of every already-cached copy of an image.
- Already fetched approval cannot be revoked instantly on disconnected devices.
  New-mode clients lose permission within the service's at-most60-second lease under
  normally functioning clocks. Existing clients retain a300-second intended lease
  measured using their device calendar clock, which is not a reliable bound under
  clock changes. They need an app update to adopt the new mode.
- Conservative selection can start late or finish early by the uncertainty/headroom.
  Normal OS scheduling is not hard real-time: a suspended process or previously drawn
  frame cannot be erased remotely. Foreground re-entry fetches again, and opening
  validates current authority instead of trusting that frame.
- A trustworthy origin clock and normally progressing monotonic clock are assumptions.
  This does not implement TrueTime or certify an Apple/provider clock-error bound.
- Sixty seconds is an operating policy, not a benchmarked optimum. Continuous active
  placements may renew five times as often as the300-second path. Foreground/enabled
  admission still applies; no new telemetry, billing plan or cost claim is introduced.
- Catalog/image requests still send no account, diary, installation or tracking data.
  Normal hosting connection metadata and destination-site privacy remain separate.

## Rollout

Deploy the compatible time headers/nonce echo and console changes first, preserving
the current publication pointer, grants, assets and D1 binding. Read back a fresh
proof through the actual public proxy. Then publish a reviewed SDK version, pin its
exact remote revision in a consuming app and select `.server`. Verify that adapter
without repeating authentication, purchase, recovery or deletion tests. SDK publication,
operational deployment and an App Store submission are distinct actions.

## Research and decisions

- [RFC3339](https://www.rfc-editor.org/rfc/rfc3339.html) and
  [RFC9557](https://www.rfc-editor.org/rfc/rfc9557.html): absolute instants and explicit
  offsets; a browser's local zone is not an advertising contract.
- [MDN datetime-local](https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/input/datetime-local):
  the input has no time-zone authority. Preserve seconds during its round trip.
- [RFC9111](https://www.rfc-editor.org/rfc/rfc9111.html): distinguish response age from
  a new approval; cache bytes must not silently renew authorization.
- [Cristian1989](https://research.ibm.com/publications/probabilistic-clock-synchronization):
  remote-clock readings have network uncertainty. The full-round-trip interval here
  is an engineering application, not a claim to implement the complete time service.
- [Gray/Cheriton1989](https://web.eecs.umich.edu/~mosharaf/Readings/Leases.pdf):
  finite leases bound disconnected-cache authority and still assume well-behaved clocks.
- [Spanner2012](https://www.usenix.org/system/files/conference/osdi12/osdi12-final-16.pdf):
  make uncertainty explicit; its hardware/time guarantees are not transferred here.
- [Apple ContinuousClock](https://developer.apple.com/documentation/swift/continuousclock):
  elapsed time continues across sleep and is separate from calendar time.
- [Guava Ticker](https://github.com/google/guava/blob/master/guava/src/com/google/common/base/Ticker.java)
  and [LocalCache](https://github.com/google/guava/blob/master/guava/src/com/google/common/cache/LocalCache.java):
  elapsed-time sources and expiry checks at actual use are relevant patterns, not dependencies.
- [Cloudflare timers](https://developers.cloudflare.com/workers/runtime-apis/performance/):
  obtain the response stamp after I/O; Worker timers do not advance during CPU execution.
- [D1 sessions](https://developers.cloudflare.com/d1/worker-api/d1-database/) and
  [KV consistency](https://developers.cloudflare.com/kv/concepts/how-kv-works/): retain
  the existing primary-session/atomic publication owner instead of adding a stale pointer store.
- [Revive Adserver](https://github.com/revive-adserver/revive-adserver): comparison
  reference for campaign lifecycle; this change does not install a second ad server.
