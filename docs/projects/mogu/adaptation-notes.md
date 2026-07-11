# mogu YuraScanner Adaptation Notes

## Target surface

mogu's FCrawler deployment exposes the public Vue blog frontend through `status.json` as `url`. There is no separate admin frontend in the deployment contract used here, so the YuraScanner adaptation targets the public web SPA only.

The frontend has no standalone login route. The login and registration UI is opened from the top-right `登录` button as an Element UI dialog. The project README records the manual baseline precondition:

1. click the top-right login button
2. click register
3. enter `userA`
4. enter nickname `userA`
5. enter password `user123456`
6. repeat password `user123456`
7. submit registration
8. enter username `userA`
9. enter password `user123456`
10. click login

## YuraScanner changes

The only source-code change needed for mogu is generic login compatibility in `src/common-utils/login-module.js`: when credentials are configured but no login form is immediately visible, YuraScanner now looks for a visible login/sign-in trigger and clicks it before retrying the existing form/formless login logic.

This is not mogu-specific route logic. It handles SPAs that use a modal login entry point instead of a `/login` page, while avoiding logout/sign-out labels. The login module also treats token-like cookies/storage as an authenticated state and reloads after same-URL modal login so SPAs that initialize user state from cookies render their post-login UI before crawling starts.

## Project-specific wrapper

`scripts/run-mogu.sh` is the only mogu-specific runner. It:

- reads the current deployment's `status.json`
- uses `status.url` as the instrumented YuraScanner start URL
- uses `status.raw_url` for pre-run account registration when available
- registers `userA / user123456` by calling the public raw backend registration endpoint
- starts YuraScanner with those credentials so the browser still performs the actual login through the UI
- creates an isolated output directory for every run
- leaves baseline-side JS/CSS prewarm disabled by default; explicit prewarm is
  retained only as a legacy diagnostic and must not replace target setup

The wrapper does not modify mogu source code, deployment files, or YuraScanner's LLM strategy. It keeps the existing DeepSeek/NewAPI provider defaults used by the MindSkip and mall runs.

## Registration and coverage note

Fresh mogu deployments do not contain the `userA` account required by `fcrawler_repos/mogu/README.md`. The wrapper creates that account before the scan through the raw URL to avoid front-end coverage noise from manual registration clicks. The YuraScanner browser still logs in normally through the instrumented URL, so login-dependent pages and actions are reachable during the scan.

If you want to perform the README's registration manually instead, set:

```bash
YURA_REGISTER_USER=0 scripts/run-mogu.sh "$STATUS"
```

Then complete the README registration flow in a browser before starting the run, or ensure the account already exists in that fresh deployment.

## Run scope

The wrapper supports the public web frontend:

```bash
scripts/run-mogu.sh "$STATUS"
```

Default credentials:

```text
username: userA
password: user123456
nickname: userA
```

## Generic action discovery core change (2026-07-11)

The original BlackWidow-derived event hook covered many Vue 2 listeners, but
had several gaps that are visible on mogu:

- the `Document` wrapper built a delegated-listener record but never added it
  to `added_events`;
- `element.onclick = handler` and similar event-property assignments were not
  collected;
- listeners on elements created before DOM insertion caused the hook to invent
  MD5 ids, mutating application DOM and potentially colliding across repeated
  nodes;
- detached/replaced elements remained strongly referenced in the global array;
- click targets with no inner text, such as mogu's search icon, were removed by
  the semantic filter even when the listener itself had been collected;
- visibility filtering left the browser at the last scrolled candidate, which
  could hide a sticky header before the selected action was executed.

The core collector hooks `EventTarget.addEventListener` before application
scripts, stores listener metadata directly on elements through a private
`Symbol`, and reconstructs the candidate set from the currently connected DOM
on every sensor snapshot. It also scans native/inline event attributes, event
properties, open shadow roots, Vue 3/React metadata, jQuery delegated selectors,
and conservative delegated-event hints. It does not add attributes or ids to
the target DOM.

`YURA_ACTION_DISCOVERY_LOG=1` prints one structured `[ACTION-DISCOVERY]` line
per snapshot with raw counts by source, event type, and tag plus the final
post-filter count. See `smoke-test-2026-07-11-action-discovery.md` for the
no-LLM mogu evidence used before integrating the shared-core change.
