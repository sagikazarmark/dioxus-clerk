//! Clerk authentication for [Dioxus] 0.7: components, hooks, server-function
//! context readers, and SSR initial auth state for web (WASM) and fullstack
//! (Axum) apps.
//!
//! # Quick start (web-only SPA)
//!
//! Mount [`ClerkProvider`] at the app root, then gate content with [`SignedIn`]
//! / [`SignedOut`] and drop in Clerk's prebuilt widgets:
//!
//! ```rust,ignore
//! use dioxus::prelude::*;
//! use dioxus_clerk::*;
//!
//! fn App() -> Element {
//!     rsx! {
//!         ClerkProvider { publishable_key: "pk_test_...",
//!             SignedOut { SignInButton { class: "btn" } }
//!             SignedIn { UserButton {} }
//!         }
//!     }
//! }
//! ```
//!
//! # Fullstack (Axum)
//!
//! Enable the `server` feature on the native build to verify Clerk sessions in
//! `#[server]` functions with `current_auth()`, installed by the
//! `ClerkAuthLayer` tower middleware. SSR initial auth state lets the client
//! hydrate without a flash of unauthenticated content.
//!
//! ```rust,ignore
//! #[server]
//! async fn whoami() -> Result<String, ServerFnError> {
//!     use dioxus_clerk::server::current_auth;
//!     Ok(current_auth()?.user_id)
//! }
//! ```
//!
//! # Reactive hooks
//!
//! [`use_auth`], [`use_user`], and [`use_session`] expose reactive auth state to
//! any descendant of [`ClerkProvider`]; [`use_clerk`] returns a lifecycle-aware
//! action facade for imperative flows.
//!
//! # Feature flags
//!
//! | Feature | Default | Enables |
//! | --- | --- | --- |
//! | *(none)* | ✅ | Client components, hooks, guards, Clerk widgets, and SSR consumption. |
//! | `server` | | Axum middleware, extractors, `#[server]` context readers, and SSR initial-state helpers. Enable on the native server build only. |
//! | `worker` | | Enables `server` with Workers `fetch` on single-threaded Cloudflare Workers. Replaces the browser client on wasm32. |
//! | `testing` | | Test helpers (`TestClerk`) that mint Clerk-shaped session tokens locally. Enable under `[dev-dependencies]` only. |
//!
//! [Dioxus]: https://dioxuslabs.com

#![forbid(unsafe_code)]
#![warn(missing_docs)]
// docs.rs passes --cfg docsrs (see [package.metadata.docs.rs]) and builds on
// nightly, where doc_cfg renders feature-requirement badges.
#![cfg_attr(docsrs, feature(doc_cfg))]

pub mod components;
pub mod core;
pub mod csp;
pub mod hooks;
pub mod options;
pub mod prelude;
pub mod ssr;

#[cfg(feature = "server")]
#[cfg_attr(docsrs, doc(cfg(feature = "server")))]
pub mod server;

#[cfg(feature = "testing")]
#[cfg_attr(docsrs, doc(cfg(feature = "testing")))]
pub mod testing;

// Curated crate-root re-exports. These lists are explicit (rather than glob
// re-exporting the modules) so the stable surface is reviewable and a new
// `pub` item in a module does not silently land at the crate root. Advanced
// types (`ClerkAuth`, `VerificationOutcome`, `InvalidTokenReason`) stay under
// `crate::core`; `crate::prelude` re-exports the everyday subset.
pub use components::{
    AuthButtonMode, ClerkFailed, ClerkLoaded, ClerkLoading, ClerkProvider, CreateOrganization,
    OrganizationList, OrganizationProfile, OrganizationSwitcher, Protect, RedirectToSignIn,
    RedirectToSignUp, SignIn, SignInButton, SignOutButton, SignUp, SignUpButton, SignedIn,
    SignedInWhenLoaded, SignedOut, SignedOutWhenLoaded, TaskSetupMFA, UserAvatar, UserButton,
    UserProfile, Waitlist,
};
pub use core::{
    AuthRequirement, AuthState, AuthStatus, ClerkError, OtherReverificationLevel, OtherStatus,
    OtherTaskKey, ReverificationLevel, Session, SessionStatus, SessionTask, SessionTaskKey, User,
};
pub use hooks::{
    ClerkActions, SessionState, UseAuth, UseAuthOptions, UseSession, UseUser, UserState, use_auth,
    use_auth_with_options, use_clear_clerk_error, use_clerk, use_clerk_error, use_session,
    use_user,
};
pub use options::{
    ClerkOptions, CreateOrganizationOptions, GetTokenOptions, JsonOptions, OrganizationListOptions,
    OrganizationProfileOptions, OrganizationSwitcherOptions, RedirectOptions, Routing,
    SignInOptions, SignOutOptions, SignUpOptions, TaskSetupMFAOptions, UserButtonOptions,
    UserProfileMode, UserProfileOptions, WaitlistOptions,
};
pub use reverification::{UseReverification, use_reverification};

/// Re-export of the exact [`serde_json`] this crate builds against.
///
/// [`serde_json::Value`] appears in the public prop surface of the Clerk widget
/// components (the `options`/`appearance`/`localization`/… escape hatches) and
/// in the `impl Into<serde_json::Value>` option arguments on the hooks, so
/// `serde_json` is part of this crate's semver contract. Build your option
/// values through this re-export to stay in lockstep with the version the
/// components deserialize with.
pub use serde_json;

// Client-side browser modules. `clerk_client` (emitted by build.rs) means
// wasm32 without the `worker` feature. The gate excludes `worker` rather than
// `server` so features stay additive: a browser-wasm build keeps the client
// path even when the `server` feature unifies in; only the explicit `worker`
// opt-in (server-on-wasm) drops it.
/// Reset page-scoped `Clerk.load()` state between wasm integration tests.
///
/// Hidden test-support hook: a mock whose load promise never settles (e.g. a
/// pending-load fixture) leaves the in-flight flag set, which would make the
/// next test's provider block in the load-in-flight wait loop. Likewise a
/// script that failed to load leaves its error recorded, which would fail the
/// next test's provider fast. Real clerk-js always settles, and real pages
/// retry by re-injecting, so this never matters outside tests.
///
/// Not part of the public API. The `__` prefix and `#[doc(hidden)]` mark it as
/// an internal hook the crate's own (external) wasm integration tests reach;
/// it is excluded from this crate's semver guarantees and may change or be
/// removed at any time.
#[doc(hidden)]
#[cfg(clerk_client)]
pub fn __reset_load_state() {
    crate::bridge::reset_load_state();
    crate::loader::reset_script_load_error();
}

mod actions;
#[cfg(clerk_client)]
mod bindings;
#[cfg(clerk_client)]
mod bridge;
mod context;
#[cfg(clerk_client)]
mod handle;
#[cfg(clerk_client)]
mod lifecycle;
#[cfg(clerk_client)]
mod loader;
mod reverification;
// Pure publishable-key decoding and script URL resolution, compiled on every
// target: the browser loader injects these URLs and `csp` (native servers and
// Workers included) has to allow them.
mod publishable_key;
mod script_urls;
#[cfg(clerk_client)]
mod ssr_document;
mod startup;

/// Long-form guides, rendered from the Markdown sources in the repository's
/// `docs/` directory.
///
/// These are `#[cfg(doc)]`-only: they exist to put the guides on docs.rs and in
/// local `cargo doc` output, versioned with the release they describe, so they
/// are reachable without leaving the API documentation.
#[cfg(doc)]
pub mod guides {
    #[doc = include_str!("../docs/fullstack.md")]
    pub mod fullstack {}

    #[doc = include_str!("../docs/react-migration.md")]
    pub mod react_migration {}

    /// Setting up an application's test suite against Clerk — offline token
    /// minting, SSR tests, and Playwright configuration.
    #[doc = include_str!("../docs/testing.md")]
    pub mod testing {}
}
