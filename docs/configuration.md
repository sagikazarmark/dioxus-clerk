# Configure Clerk in a Dioxus app

Mount one `ClerkProvider` per document, at the app root or in a shared route
layout. It can emit an SSR seed script, so keep it outside elements such as
`table`, `ul`, `ol` and `p`. Configuration is read at first mount; changing
the props later does not reconfigure clerk-js.

## Supply the publishable key

Create an application in the Clerk dashboard and copy its
[publishable key](https://clerk.com/docs/guides/development/clerk-environment-variables#clerk-publishable-and-secret-keys)
(`pk_test_…` in development or `pk_live_…` in
production). A browser-only app must pass `publishable_key`. For fullstack,
pass it during server rendering; the browser can omit the prop only when the
SSR seed already contains the key.

| Source | When to use it |
|---|---|
| `env!("CLERK_PUBLISHABLE_KEY")` | Fail the build if missing. The demo uses the same value for both the browser and the server builds. |
| `option_env!("CLERK_PUBLISHABLE_KEY")` | Get `Option<&str>` at compile time and provide a fallback if needed. |
| `std::env::var("CLERK_PUBLISHABLE_KEY")` | Read the runtime environment on a native server, never in browser wasm. |
| A string constant | A small local example with a **publishable** key. |
| A `/config` response or the SSR seed | Choose a key per deployment or tenant. Wait for it before mounting the provider. |

If the prop and seed disagree, the prop wins and `use_clerk_error()` reports
a warning. Keep the **secret** key (`sk_test_…` or `sk_live_…`) exclusively
in the server environment or secret store for `ClerkAuthLayer`.

## Route sign-in and sign-up

Set the URLs on the provider. A fallback applies when there is no redirect
URL; a force redirect overrides it. Here the app uses Dioxus Router (enable
`dioxus/router`) and renders `Outlet::<Route>` in a shared layout:

```rust,ignore
let nav = use_navigator();
rsx! {
    ClerkProvider {
        publishable_key: env!("CLERK_PUBLISHABLE_KEY"),
        sign_in_url: "/sign-in",
        sign_up_url: "/sign-up",
        sign_in_fallback_redirect_url: "/dashboard",
        sign_up_fallback_redirect_url: "/dashboard",
        router_push: move |path: String| { let _ = nav.push(path); },
        router_replace: move |path: String| { let _ = nav.replace(path); },
        Outlet::<Route> {}
    }
}
```

Pass `router_push` and `router_replace` on the provider that first loads
clerk-js. The page's single `Clerk.load()` call installs a JavaScript wrapper
for each callback you supply. A replacement provider can change the callbacks
those wrappers invoke, but it cannot add a wrapper omitted at first load.
See the [demo layout and route definitions](https://github.com/sagikazarmark/dioxus-clerk/blob/main/demo/src/app.rs).

For `Routing::Path`, set the widget's `path` to the page URL and match Clerk's
child paths too. An OAuth or SSO flow may return to `/sign-in/sso-callback`.
Add `#[route("/sign-in/:..segments")]` with `segments: Vec<String>` alongside
`/sign-in` and render the same sign-in page for both. Do the same for sign-up.
Use `Routing::Hash` to keep Clerk's internal routes out of the app path:

```rust,no_run
use dioxus::prelude::*;
use dioxus_clerk::{Routing, SignIn, serde_json};

#[component]
fn SignInPage() -> Element {
    rsx! {
        SignIn {
            routing: Routing::Hash,
            fallback: rsx! { div { "Loading sign-in…" } },
            options: serde_json::json!({
                "appearance": { "variables": { "colorPrimary": "blue" } }
            }),
        }
    }
}
```

Use named props for common settings, typed builders such as `SignInOptions`
for reusable options, or raw JSON for clerk-js keys without a named prop.
Explicit props win over `options` for the same key.

## Load scripts and set a Content Security Policy

By default the provider injects clerk-js 6 and `@clerk/ui` 1 from the
instance's Frontend API host. To serve your own bundles, set `clerk_js_url`
and `clerk_ui_url` together. Supply `script_nonce` for a nonce-based policy.

```rust,no_run
use dioxus::prelude::*;
use dioxus_clerk::{ClerkProvider, SignIn};

#[component]
fn Login(key_value: String, nonce: String) -> Element {
    rsx! {
        ClerkProvider {
            publishable_key: key_value,
            script_nonce: nonce,
            clerk_js_url: "https://cdn.example.com/clerk.browser.js",
            clerk_ui_url: "https://cdn.example.com/ui.browser.js",
            SignIn {}
        }
    }
}
```

`proxy_url` routes Frontend API requests and default bundle URLs through a
reverse proxy. With a production key, `domain` can route them to a satellite
domain. If you load scripts yourself before mounting, set `load_clerk_js:
false`. Put `data-clerk-publishable-key` and, when applicable,
`data-clerk-proxy-url` or `data-clerk-domain` on the clerk-js script tag:
clerk-js reads these before `Clerk.load()`.

On any target, including a Worker, derive Clerk's CSP sources from the same
settings. Mirror any `proxy_url` or `domain` with `with_proxy_url` or
`with_domain` as well.

```rust,no_run
use dioxus_clerk::csp::ClerkCsp;
use std::collections::{BTreeMap, BTreeSet};

fn add_clerk_sources(pk: &str, policy: &mut BTreeMap<String, BTreeSet<String>>) {
    let clerk = ClerkCsp::from_publishable_key(pk)
        .expect("a Clerk publishable key")
        .with_clerk_js_url("https://cdn.example.com/clerk.browser.js")
        .with_clerk_ui_url("https://cdn.example.com/ui.browser.js");

    for (directive, sources) in clerk.directives() {
        policy.entry(directive.into()).or_default().extend(sources.iter().cloned());
    }
}
```

Merge sources per directive; `ClerkCsp` does not build the whole header.
Add your app's own sources such as `'self'` and `'wasm-unsafe-eval'`.
Clerk widgets use runtime CSS-in-JS and need `style-src 'unsafe-inline'`.
See the [complete header example](https://docs.rs/dioxus-clerk/latest/dioxus_clerk/csp/).
