# Clerk actions and session tasks

Call hooks in a component under `ClerkProvider` and use the returned handles
in event handlers. `use_clerk()` works in shared components without target
guards. Actions run only in the browser, after clerk-js loads.

## Use your own buttons

`SignInButton`, `SignUpButton` and `SignOutButton` render native buttons and
treat children as contents. If your design system already renders a button,
call an action instead of nesting buttons.

```rust,no_run
use dioxus::prelude::*;
use dioxus_clerk::*;

#[component]
fn AccountActions() -> Element {
    let clerk = use_clerk();
    let mut error = use_signal(|| None::<String>);
    rsx! {
        SignedOut {
            button {
                class: "btn btn-primary",
                onclick: move |_| clerk.open_sign_in(),
                "Sign in"
            }
            button {
                onclick: move |_| clerk.open_sign_up_with_options(
                    SignUpOptions::new().routing(Routing::Hash)
                ),
                "Sign up"
            }
        }
        SignedIn {
            button {
                onclick: move |_| async move {
                    if let Err(err) = clerk.try_sign_out().await {
                        error.set(Some(err.to_string()));
                    }
                },
                "Sign out"
            }
            if let Some(message) = error() {
                p { "{message}" }
            }
        }
    }
}
```

Plain actions run in request order and report failures through
`use_clerk_error()`. If initialization fails, queued actions are discarded.
Await `try_*` methods for local error handling or to sequence work. They
return `ClerkError::UnsupportedTarget` outside the browser client.
`use_auth()` also provides `sign_out()` and
`sign_out_with_options(SignOutOptions::new().redirect_url("/"))`.

## Request a token

Capture `let auth = use_auth();` in your component. In an async handler,
`auth.get_token().await` returns `Result<Option<String>, ClerkError>`.
Handle `Ok(None)` when there is no token. For your own server, send the
session token as `Authorization: Bearer <token>` over HTTPS, as in the
[demo](https://github.com/sagikazarmark/dioxus-clerk/blob/main/demo/src/examples/server_call.rs).

For a third-party API that expects a named Clerk JWT template, pass the
handle to a helper like this one. Replace the template and organization ID
with your own. A template token without `sid` will not authenticate against
the default `ClerkAuthLayer`.

```rust,no_run
use dioxus_clerk::{ClerkError, GetTokenOptions, UseAuth};

async fn api_token(auth: UseAuth) -> Result<Option<String>, ClerkError> {
    auth.get_token_with_options(
        GetTokenOptions::new()
            .template("api")
            .organization_id("org_2ghi")
            .leeway_in_seconds(30),
    ).await
}
```

## Require step-up reverification

Let the server decide whether a sensitive action needs a fresh factor.
Map a Clerk reverification hint in a 403 response with
`ClerkError::from_reverification_hint(&body)`; other failures should stay
errors. Your action must return `Result<T, ClerkError>`. On
`ClerkError::NeedsReverification`, `guard` opens the prompt and retries
**once** after success. A dismissed prompt returns
`ClerkError::ReverificationCancelled`.

In a component with an application-defined `delete_account` request:

```rust,ignore
let reverify = use_reverification();
let mut status = use_signal(String::new);
rsx! {
    button {
        onclick: move |_| async move {
            let outcome = reverify.guard(|| delete_account()).await;
            status.set(match outcome {
                Ok(_) => "Account deleted".into(),
                Err(ClerkError::ReverificationCancelled) => "Cancelled".into(),
                Err(err) => err.to_string(),
            });
        },
        "Delete account"
    }
    p { "{status}" }
}
```

The [interactive example](https://clerk-demo.dioxus.cc/reverification)
simulates the server challenge so you can exercise the prompt.

## Complete a pending session task

Pending sessions count as signed out by default. Opt the relevant `SignedIn`
and `SignedOut` gates into pending sessions to show a task instead of the
sign-in button. Read `current_task` from `use_session()` and mount the
multifactor authentication (MFA) setup widget for `setup-mfa`. Set
`redirect_url_complete` to the page Clerk should open after all pending
tasks are complete:

```rust,no_run
use dioxus::prelude::*;
use dioxus_clerk::*;

#[component]
fn Onboarding() -> Element {
    let task = use_session().session().and_then(|session| session.current_task);
    rsx! {
        SignedOut { treat_pending_as_signed_out: false, SignInButton {} }
        SignedIn { treat_pending_as_signed_out: false,
            match task.map(|task| task.key) {
                Some(SessionTaskKey::SetupMfa) => rsx! {
                    TaskSetupMFA { redirect_url_complete: "/" }
                },
                Some(key) => rsx! { p { "Pending task: {key}" } },
                None => rsx! { UserButton {} },
            }
        }
    }
}
```

Alternatively, pass `ClerkOptions::new().task_urls(dioxus_clerk::serde_json::json!({
"setup-mfa": "/onboarding/mfa" }))` as the provider's `options` prop to let
clerk-js route pending users automatically. Provide a page for each configured
URL. A pending session has no verified organization permissions.
