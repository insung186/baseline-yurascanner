# mall YuraScanner Adaptation Notes

## Project-specific wrapper

`scripts/run-mall.sh` is the only mall-specific runner. It reads the current deployment's `status.json`, chooses `app_url` for app runs or `admin_url` for admin runs, starts from the correct login hash route, sets the default mall credentials, and creates an isolated output directory for every run.

The wrapper does not modify mall code or deployment files.

## Login compatibility

mall's app login page is a uni-app SPA view. It has username and password `<input>` elements, but it does not render a native `<form>`, and its login button is a custom `<uni-button>` element.

YuraScanner's existing login module already handled ordinary forms and Element UI buttons for MindSkip. For mall app, it now has a generic fallback:

- find visible username and password inputs when no form exists
- type the configured credentials
- click a likely submit/login element, including custom elements such as `uni-button`
- tolerate SPA login flows that update route/state without a full navigation

This is a generic SPA login compatibility path; it does not encode mall routes, tokens, APIs, or application internals.

mall admin renders a normal Element Plus form, but there are two buttons: `登录` and `获取体验账号`. The login module now prefers submit buttons whose text looks like a login/submit action instead of blindly clicking the last button in the form. It also types credentials with a short delay so Vue/Element input models stay synchronized with the DOM values.

When the current URL is a login route, the login module also allows extra time for the SPA login component to mount before deciding that no login form exists. After submitting credentials, it waits until the SPA visibly leaves the login route, for example from `#/login` to `#/home`. This matters for mall admin because hash-router navigation does not always trigger Puppeteer's normal `waitForNavigation`, and starting autotask too early would generate tasks from the login page.

mall admin's frontend config creates its axios client with a 5 second request timeout. Under the instrumented JS proxy and a cold browser session, the browser-side login request can exceed that frontend timeout even when the backend API itself responds quickly. The login module therefore installs a browser-local XMLHttpRequest timeout floor before submitting credentials. The default floor is 60000 ms and can be overridden with:

```bash
YURA_LOGIN_XHR_TIMEOUT_MS=60000 scripts/run-mall.sh admin "$STATUS"
```

This is injected only into the YuraScanner browser page during login; it does not modify mall source code, built assets, deployment files, or API behavior.

On a completely fresh mall deployment, the first Chrome visit to admin also forces `JSProxyInstrumenter` to instrument and cache the admin JavaScript chunks. That one-time proxy work can make the first YuraScanner login appear to fail while the second run succeeds against a warm cache. The mall wrapper now prewarms the admin JS/CSS assets through the proxy before starting YuraScanner. This fills only the JS instrumentation cache and source inputs; it does not execute the SPA, log in, mutate mall database state, or add frontend coverage hits. It can be disabled with:

```bash
YURA_PREWARM_ASSETS=0 scripts/run-mall.sh admin "$STATUS"
```

If the login API succeeds but the hash router is still on `#/login`, the login module also checks for token-like browser storage and leaves the login route via the generic SPA root hash `#/`.

## Run scope

The wrapper supports both mall front app and admin SPA baseline runs:

```bash
scripts/run-mall.sh app "$STATUS"
scripts/run-mall.sh admin "$STATUS"
```

The admin run starts from `http://.../admin/#/login` and uses `test / 123456` by default.
