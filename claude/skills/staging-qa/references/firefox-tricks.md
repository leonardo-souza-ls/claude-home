# Firefox DevTools MCP tricks (verified 2026-09-23)

What does NOT work in this setup: `evaluate_chrome_script` (sandbox, no `Services`, `Components.classes`
undefined), `set_firefox_prefs` / `get_firefox_prefs` (system access disabled). Do not spend time on them.

What DOES work: open `about:config` in its own tab (`new_page` with `about:config`, click "Accept the Risk and
Continue" via `take_snapshot` + `click_by_uid`). That page runs in the PARENT process (`Services.appinfo.processType`
is 0), and `evaluate_script` there has full `Services` and `Components.interfaces`. Switch tabs with `select_page`
(by URL substring). State on `window` in that tab persists while the tab is open.

## Block or fail a request (simulate a missing chunk, dead API)

```js
() => { const Ci = Components.interfaces, Cr = Components.results;
  const st = window.__qa = { pattern: 'index-ABC123.js', maxBlocks: 1, count: 0, seen: [], blocked: [] };
  const obs = { observe(subject) { try { const ch = subject.QueryInterface(Ci.nsIHttpChannel); const u = ch.URI.spec;
    if (u.indexOf('/assets/') === -1) return; st.seen.push(u);
    if (st.pattern && u.indexOf(st.pattern) > -1 && st.count < st.maxBlocks) { st.count++; st.blocked.push(u); ch.cancel(Cr.NS_ERROR_NET_RESET); }
  } catch (e) {} } };
  Services.obs.addObserver(obs, 'http-on-modify-request'); window.__qaObs = obs; return 'ok'; }
```

## Redirect a request to a stale/non-existent name (real 404 from the edge)

```js
() => { const Ci = Components.interfaces; const r = window.__qaRedirect = { from: /\/assets\/logo-[A-Za-z0-9_-]+\.js$/, log: [] };
  const obs = { observe(subject) { try { const ch = subject.QueryInterface(Ci.nsIHttpChannel); const u = ch.URI.spec;
    if (!r.from.test(u) || u.indexOf('STALE0000') > -1) return;   // guard: do not match the redirected URL again
    const stale = u.replace(/-[A-Za-z0-9_-]+\.js$/, '-STALE0000.js'); r.log.push(u + ' -> ' + stale);
    ch.redirectTo(Services.io.newURI(stale)); } catch (e) { r.log.push('err ' + e); } } };
  Services.obs.addObserver(obs, 'http-on-modify-request'); window.__qaObs2 = obs; return 'ok'; }
```
Without the guard the observer re-matches its own redirect and loops to Firefox's redirect cap (20 entries in the
log per request). The final response is still delivered, but keep the guard.

## Clear the HTTP cache

```js
() => { Services.cache2.clear(); return 'cleared'; }
```
Needed because `cache-control: public, max-age=...` responses from the old build survive a deploy. A cached fresh
entry is served without going through the observer, so block tests need either a cleared cache or a never-fetched URL.

## Cleanup (always)

```js
() => { Services.obs.removeObserver(window.__qaObs, 'http-on-modify-request'); Services.obs.removeObserver(window.__qaObs2, 'http-on-modify-request'); return 'removed'; }
```
Or close the about:config tab. No prefs were touched.

## Reading state from the app tab

```js
async () => { await new Promise(r => setTimeout(r, 5000)); return {
  url: location.href, contentType: document.contentType,
  text: document.body.innerText.replace(/\s+/g, ' ').slice(0, 300),
  storage: sessionStorage.getItem('ls:stale-chunk-reloaded-at'),
  assets: performance.getEntriesByType('resource').filter(e => e.name.includes('/assets/')).map(e => e.name.split('/assets/')[1] + ' ' + (e.responseStatus ?? '?')) }; }
```
`list_network_requests` resets on tab switch; `performance.getEntriesByType('resource')` does not.
`list_console_messages` catches module-load errors ("was blocked because of a disallowed MIME type").
Screenshots: `screenshot_page` with `saveTo: /tmp/<KEY>/NN-<what>.png`, then Read the file once to check it.
