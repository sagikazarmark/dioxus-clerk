# Render auth state during startup and hydration

Use `use_auth().status()` to choose which UI to show. Use `is_loaded()` when
you need the browser's clerk-js lifecycle to have finished. These answer
different questions: server-side rendering (SSR) can establish a signed-in
session before any JavaScript has run.

## Choose a rendering gate

| What the app knows | `status()` | What you can render |
|---|---|---|
| No auth answer yet | `Loading` | A placeholder; neither plain gate renders. |
| No active session | `SignedOut` | `SignedOut`, or `SignedOutWhenLoaded` to wait for browser confirmation. |
| Verified signed-in SSR seed | `SignedIn` | `SignedIn` and the known identifiers. Browser details may still be absent. |
| Active browser session | `SignedIn` | Account controls and hydrated user and session details. |

The server-rendered `ClerkProvider` emits an SSR seed in
`<script id="__clerk_initial_state">`. It carries auth facts and optionally
the publishable key, never browser loadedness. Only use
`dioxus_clerk::server::ssr::initial_state_script` for custom HTML shells
without a server-rendered provider. Two scripts would duplicate the ID.

At startup the provider reads the seed once. A missing or malformed seed
leaves auth loading; malformed JSON also produces a warning. A signed-in
snapshot makes `user_id()`, `session_id()`, `org_id()` and `org_slug()`
available through `use_auth()` when present. Transient loading observations
preserve known signed-in state while the browser catches up.

`window.Clerk` appearing means the script ran. Only after `Clerk.load()`
completes does `is_loaded()` become true. `use_user()` and `use_session()`
expose `status()`, `is_loaded()` and `is_signed_in()` alongside optional
`user()` and `session()` details. A missing `User` alone does not mean the
visitor is signed out.

To avoid flashing a sign-in button while clerk-js checks an anonymous SSR
snapshot, delay the signed-out branch. Use `SignedInWhenLoaded` similarly
when signed-in content needs browser details.

```rust,no_run
use dioxus::prelude::*;
use dioxus_clerk::*;

#[component]
fn AccountNav() -> Element {
    rsx! {
        SignedOutWhenLoaded {
            fallback: rsx! { p { "Checking auth…" } },
            SignInButton { class: "btn", "Sign in" }
        }
        SignedIn { UserButton {} }
        ClerkFailed { p { "Auth failed to initialize." } }
    }
}
```

## Handle loading and errors

`ClerkLoading` renders during initialization, `ClerkLoaded` after a successful
load and `ClerkFailed` on a terminal initialization failure. Check the key,
allowed origins, network and script policy if startup fails. Fix the cause
and reload; dismissing an error does not retry initialization.

`use_clerk_error()` also reports recoverable startup warnings and failures of
scheduled actions. These do not unmount `ClerkLoaded` content. Clear them
with `use_clear_clerk_error()`; fatal load errors take precedence and cannot
be cleared.

```rust,no_run
use dioxus::prelude::*;
use dioxus_clerk::*;

#[component]
fn AuthNotice() -> Element {
    let error = use_clerk_error();
    let clear = use_clear_clerk_error();
    let error = error.read();
    rsx! {
        if let Some(error) = error.as_ref() {
            div {
                span { "{error}" }
                ClerkLoaded {
                    button { onclick: move |_| clear.call(()), "Dismiss" }
                }
            }
        }
    }
}
```

## Gate organization UI

`Protect` shows its fallback while loading or when the requirement fails.
If you specify both a permission and a role, the permission takes precedence.
Branch on `use_auth().is_loading()` separately if you want to distinguish
loading from denial.

```rust,no_run
use dioxus::prelude::*;
use dioxus_clerk::Protect;

#[component]
fn InvoiceLinks() -> Element {
    rsx! {
        Protect { role: "org:admin", a { href: "/admin", "Admin" } }
        Protect {
            permission: "org:invoices:create",
            fallback: rsx! { span { "No access" } },
            a { href: "/invoices/new", "Create invoice" }
        }
    }
}
```

`has_role()`, `has_permission()` and
`use_auth().has(&AuthRequirement::permission("org:invoices:create"))` use
the same server-verified claims. Without those claims, including in an
unseeded SPA, role and permission checks fail closed. Browser updates keep
the claims only while the user, session and active organization still match.
After switching organizations, get a fresh verified snapshot. Always check
access on the server before returning data or performing the action.
