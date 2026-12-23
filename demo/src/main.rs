//! dioxus-clerk demo: binary entry point.
//!
//! The demo is a docs-by-example gallery: every page mounts a real feature
//! *and* renders that feature's own source (via the compile-time `code!`
//! macro), so the snippet you read is exactly the code that runs.
//!
//! The UI lives in [`app`] (router + shell), [`components`] (shared presentation),
//! [`pages`] (grouped by navigation section), and [`examples`] (the small, pure components the
//! pages both mount and quote). The Cloudflare Worker lives in `worker/`.

mod app;
mod components;
mod examples;
mod pages;
mod server_api;

#[cfg(not(feature = "server"))]
fn main() {
    dioxus::launch(app::App);
}

#[cfg(feature = "server")]
fn main() {
    dioxus::serve(|| async {
        Ok(dioxus::server::router(app::App)
            .merge(server_api::whoami_router())
            .layer(clerk_auth_layer()))
    });
}

#[cfg(feature = "server")]
fn clerk_auth_layer() -> dioxus_clerk::server::ClerkAuthLayer {
    let config = dioxus_clerk::server::ClerkAuthLayerConfig::from_env().expect("CLERK_SECRET_KEY");
    dioxus_clerk::server::ClerkAuthLayer::from_config(config).expect("default Clerk auth config")
}
