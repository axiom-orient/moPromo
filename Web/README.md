# Browser analytics

Copy `promotion-analytics.js` to your own site with a content-hash filename. Load
it as a classic deferred script with `data-promotion-product` (approved public
product key), `data-promotion-endpoint` (explicit same-origin ingestion URL), and
`data-promotion-environment="production"`. Add
`data-promotion-store="app_store"` to actual HTTPS Apple Store anchors.

The script reports one `web_view/observed` when this document becomes visible,
and `store_click/requested` for trusted clicks. It does not wait for ingestion,
change links, prevent navigation, create storage/cookies/visitor IDs, send the
URL/referrer, or retry failed events. GPC and DNT suppress collection. A static
`?mp_debug=1` selects separate diagnostic counts; it is not authentication.
Transport failures emit `mopromo:metrics-error` with a fixed diagnostic code.

Reports count observations, not unique visitors or confirmed installs. A native
Universal Link can open an app without creating a browser view. Unmodified
landing URLs have no campaign attribution: website counts must not be joined
to native clicks as one person's conversion or a campaign conversion rate.
