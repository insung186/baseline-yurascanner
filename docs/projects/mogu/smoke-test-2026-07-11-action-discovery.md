# mogu YuraScanner Action Discovery Smoke Test - 2026-07-11

## Scope

- Target: mogu public Vue frontend
- Role: unauthenticated web smoke (action extraction does not require login)
- YuraScanner branch: `yura/mogu-action-core`
- Base commit: `22d729fa03f95c79f61e8d18e94ed46a8eae5b20`
- Worktree: `/home/lzn/fcrawler/baselines/yurascanner-mogu-action-core`
- Previous formal-like evidence inspected:
  `/home/lzn/fcrawler/baselines/yurascanner/output/runs/mogu-yura_web-gpt-sol-0711-web-20260711T014649Z-1606218`
- Previous target runtime inspected:
  `/home/lzn/fcrawler/fcrawler_repos/mogu/.runtime/mogu/yura_web-gpt-sol-0711/status.json`
- Smoke target: existing `mogu_debug` compose deployment, instrumented web
  container port `http://localhost:36521/#/`
- Full YuraScanner/LLM scan: not run

The prior `yura_web-gpt-sol-0711` deployment was stopped. The already-running
`mogu_debug` deployment was reused for browser-only validation; no deployment
files, data, accounts, or containers were changed.

## Baseline evidence

The old collector was injected into the smoke target and queried through
`PageWrapper.getUniqueClickables()`:

```text
static DOM candidates: 129
recorded addEventListener calls: 174
connected unique click-listener elements: 146
post-filter actions: 31
```

The old hook did find some Vue-bound non-native actions, including
`div.loadContent`. It nevertheless mutated many elements by assigning MD5 ids
when listeners were attached before DOM insertion. Its `Document` wrapper did
not append delegated events, and empty-text targets were filtered out.

The previous run found 10 URL records and zero forms. Its generated task
`22. Load more posts` stopped at zero steps. These observations are context,
not a controlled coverage comparison.

## Synthetic mechanism check

A no-network data-page check exercised the real preload collector and
`PageWrapper` filter. It included a native button plus div actions registered
by inline `onclick`, `element.onclick = ...`, direct `addEventListener`, a
document-delegated listener, post-load dynamic creation/binding, and an
empty-text element with a semantic id/class fallback.

```text
discovered ids: native, inline, property, listener, empty, dynamic, delegated
raw candidates: 7
post-filter actions: 7
executed handlers: inline, property, listener, delegated, dynamic, empty
```

All expected candidates were discovered and all six invoked test handlers ran.

## mogu discovery comparison

The enhanced collector was then queried on the same loaded homepage:

```text
[ACTION-DISCOVERY] {
  "total": 162,
  "sources": {
    "native": 130,
    "addEventListener": 146,
    "delegated-heuristic": 6
  },
  "eventTypes": {"click": 162, "mousedown": 1},
  "tags": {
    "a": 122, "h2": 1, "span": 1, "li": 9, "p": 2,
    "button": 7, "div": 12, "img": 8
  },
  "delegatedEventTypes": ["mousedown", "mouseup", "click"],
  "filtered": 35
}
```

Compared on fresh pages, post-filter actions increased from 31 to 35. The
important new semantic actions were the empty-text Vue targets that the old
semantic filter discarded, including:

```text
<h2 id=2>mnavh</h2>
<p id=3>search ico</p>
<button id=9>el carousel button</button>
<button id=10>el carousel button</button>
<div id=33>点击加载更多</div>
```

The exact raw totals are page-state dependent because carousel and API content
are dynamic. The controlled result is the presence of these actions in the
sensor's abstract page and their execution effects below.

## mogu execution and exploration evidence

The search icon was selected from `getUniqueClickables()` and executed through
`PageWrapper.clickElement()`, the same method used by the actuator:

```text
action label: search ico
before: search_bar, no focused input
after:  search_bar search_open, active input name=keyboard
click result: true (DOM click fallback used because the pseudo-element target
had no Puppeteer-clickable box)
scroll position before filter: 0
scroll position after filter:  0
```

The existing `div.loadContent` action was also executed through the same path:

```text
blog entries: 15 -> 28
post-filter actions: 35 -> 47
raw candidates: 162 -> 214
```

This proves both an otherwise omitted action (`search ico`) and a dynamically
expanding Vue action (`loadContent`) can be represented and executed. The
second action exposed 12 more usable actions after new blog cards were added,
which is direct small-scale evidence of improved exploration opportunity.

## Result

- Smoke status: passed
- New action extraction: observed in the sensor abstract page
- New action execution: observed through real Mogu UI state change
- Dynamic post-action extraction: observed after the DOM/API update
- Fatal errors: none
- Ready for a later controlled regression/formal run: yes, after shared-core
  review and smoke tests on existing MindSkip and mall targets
- Stop reason: required adaptation evidence obtained; full scan intentionally
  not started

## Known limitations

- Arbitrary native delegated listeners do not expose their selector. The
  collector resolves jQuery selectors and framework metadata where possible,
  then uses conservative semantic hints; it cannot infer every custom routing
  predicate.
- Closed shadow roots and cross-origin iframe DOMs are not enumerable from the
  main page context.
- Keyboard-only, drag, touch-only, hover-only, canvas/WebGL hit regions, and
  gesture sequences are outside the current `CLICK` actuator abstraction.
- Listener metadata for `{once: true}` can remain after the browser consumes
  the listener; normal `removeEventListener` calls are tracked.
- Class/id semantic fallback makes icon-only actions usable but may add noisy
  labels. The existing visibility, length, and duplicate filters still apply.
- This smoke demonstrates increased reachable actions, not a statistically
  controlled URL/form coverage improvement.
