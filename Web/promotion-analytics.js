/* MoPromo Web: opt-in publisher integration, anonymous counters, no persistent state. */
(() => {
  'use strict';
  const script = document.currentScript;
  const product = script?.dataset.promotionProduct;
  if (!/^[a-z0-9._-]{1,128}$/.test(product || '')) return;
  let endpoint;
  try {
    endpoint = new URL(script.dataset.promotionEndpoint,location.origin);
    if (!script.dataset.promotionEndpoint || endpoint.origin !== location.origin
        || endpoint.username || endpoint.password || endpoint.search || endpoint.hash) return;
  } catch { return; }
  const configuredEnvironment = script.dataset.promotionEnvironment;
  if (!['production','debug'].includes(configuredEnvironment)) return;
  const environment = new URLSearchParams(location.search).get('mp_debug') === '1' ? 'debug' : configuredEnvironment;
  const denied = () => navigator.globalPrivacyControl === true || ['1','yes'].includes(navigator.doNotTrack);
  const diagnostic = code => window.dispatchEvent(new CustomEvent('mopromo:metrics-error',{detail:{code}}));
  function send(name,result,extra = {}) {
    if (denied()) return;
    void fetch(endpoint.href,{
      method:'POST',headers:{'Content-Type':'application/json'},credentials:'omit',
      redirect:'error',cache:'no-store',referrerPolicy:'no-referrer',keepalive:true,
      body:JSON.stringify({schemaVersion:1,name,result,product,environment,...extra})
    }).then(response => { if (!response.ok) diagnostic('http_'+response.status); })
      .catch(() => diagnostic('transport'));
  }
  let viewed = false;
  function view() {
    if (viewed || document.visibilityState !== 'visible' || denied()) return;
    viewed = true;
    send('web_view','observed');
  }
  window.addEventListener('pageshow',view);
  document.addEventListener('visibilitychange',view);
  document.addEventListener('click',event => {
    if (!event.isTrusted || event.defaultPrevented) return;
    const anchor = event.target?.closest?.('a[data-promotion-store="app_store"]');
    if (!anchor) return;
    try {
      const url = new URL(anchor.href);
      if (url.protocol !== 'https:' || url.hostname !== 'apps.apple.com' || url.username || url.password
          || url.port && url.port !== '443') return;
    } catch { return; }
    send('store_click','requested',{store:'app_store'});
  });
  view();
})();
