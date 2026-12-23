# Verify sessions on the server

Use the same `ClerkProvider` in the browser and on the server. In a native
Dioxus fullstack app, wrap the application router in `ClerkAuthLayer` to
verify requests before server-side rendering (SSR) and server functions.
On Cloudflare Workers, build a separate Worker for your API routes.

**The layer does not reject requests.** Require verified auth and check
access to the requested resource in every private handler. A UI gate such as
`SignedIn` or `Protect` only decides what to render.

## Native Dioxus fullstack

Starting from the [web quick start](https://github.com/sagikazarmark/dioxus-clerk#quick-start),
replace the dependency entries in `Cargo.toml` and add these features. Move
`dioxus/web` out of the unconditional dependency so the native binary only
includes the server renderer.

```toml
[dependencies]
dioxus = { version = "0.7.10", features = ["fullstack"] }
dioxus-clerk = "0.9"

[features]
default = []
web = ["dioxus/web"]
server = ["dioxus/server", "dioxus-clerk/server"]
```

Keep the imports and `App` in `src/main.rs`. Replace `main` and add a server
function. This example needs the application's Dioxus fullstack features.

```rust,ignore
#[cfg(not(feature = "server"))]
fn main() {
    dioxus::launch(App);
}

#[cfg(feature = "server")]
fn main() {
    use dioxus_clerk::server::ClerkAuthLayer;

    dioxus::serve(|| async {
        let auth = ClerkAuthLayer::from_env().expect("configure CLERK_SECRET_KEY");
        Ok(dioxus::server::router(App).layer(auth))
    });
}

#[server]
async fn whoami() -> Result<String, ServerFnError> {
    Ok(dioxus_clerk::server::current_auth()?.user_id)
}
```

Export `CLERK_PUBLISHABLE_KEY` for both builds. Set `CLERK_SECRET_KEY` from
the **same Clerk instance** in the native server's runtime environment. Never
embed the secret with `env!`, put it in the SSR seed or send it to the browser.
Run with the Dioxus 0.7 CLI:

```bash
dx serve --fullstack \
  @client --platform web --features web \
  @server --platform server --features server
```

Sign in and reload. The server can render the signed-in branch immediately.
Calling `whoami().await` from a browser event handler now returns the verified
user ID. The browser sends the `__session` cookie on same-origin requests.
With `server` enabled, `ClerkError` converts to `ServerFnError` via `?`.
See the [demo server functions and bearer route](https://github.com/sagikazarmark/dioxus-clerk/blob/main/demo/src/server_api.rs)
for both request styles.

## Axum handlers and verification outcomes

For regular Axum handlers, put `.layer(auth)` on the router after adding
routes. Use `ClerkAuth` on private endpoints and `Option<ClerkAuth>` when
anonymous access is intentional.

```rust,no_run
#[cfg(feature = "server")]
mod handlers {
    use dioxus_clerk::server::ClerkAuth;

    pub async fn private_handler(auth: ClerkAuth) -> String {
        auth.user_id
    }

    pub async fn public_handler(auth: Option<ClerkAuth>) -> String {
        auth.map(|auth| auth.user_id).unwrap_or_else(|| "anonymous".into())
    }
}
```

| `VerificationOutcome` | `current_auth()` / `ClerkAuth` | `current_auth_opt()` / `Option<ClerkAuth>` | SSR seed |
|---|---|---|---|
| `Valid` | Verified identity | `Some(auth)` | Signed in |
| `Missing` or `Invalid` | 401 | `None` | Signed out |
| `Unavailable` | 503 | 503 | Unverified |

The HTTP statuses apply to the default Axum rejection or the converted server
function error. `current_auth()` distinguishes `ClerkError::TokenExpired`
from other invalid credentials. To inspect the outcome directly, read
`current_outcome()` or the `VerificationOutcome` request extension. No
extension means the layer did not run; SSR leaves auth unresolved. Outside a
Dioxus fullstack context both auth readers return `ClerkError::NoServerContext`.

## Configure verification

The layer accepts `Authorization: Bearer <token>` or a `__session` cookie.
For bearer requests, use the session token from `use_auth().get_token().await`.
The verifier checks the RS256 signature against your instance's JSON Web Key
Set (JWKS), validates timestamps and requires `exp`, a nonempty `sub` and,
by default, a nonempty `sid`. JWT-template tokens without `sid` are rejected.
Only opt into `allow_non_session_tokens()` on a verifier intended for that
purpose, with a matching audience restriction.

Use `ClerkAuthLayer::new(secret)` for a secret supplied by a secret store.
To restrict tokens from a shared instance, use `ClerkAuthLayerConfig`:

```rust,no_run
#[cfg(feature = "server")]
fn auth_layer() -> Result<dioxus_clerk::server::ClerkAuthLayer, dioxus_clerk::ClerkError> {
    use dioxus_clerk::server::{ClerkAuthLayer, ClerkAuthLayerConfig};

    let config = ClerkAuthLayerConfig::from_env()?
        .add_issuer("https://clerk.example.com")
        .add_authorized_party("https://app.example.com");
    ClerkAuthLayer::from_config(config)
}
```

Replace the example origins with the token issuer and application origin.
By default the layer does not restrict issuer (`iss`), audience (`aud`) or
authorized party (`azp`). An authorized-party list checks `azp` when present;
tokens without it still pass that check. Use `add_audience` for tokens minted
with a specific audience.

The default fetches and caches keys from Clerk. If you override the Backend
API base URL with `with_backend_api_base_url`, use a trusted HTTPS endpoint
including the API version: it receives the secret key and supplies `/jwks`.
`with_static_jwks` disables fetching and rotation; update pinned keys yourself.
Verification does not consult live session state. For immediate revocation,
check the session separately instead of waiting for token expiry.

## Organization claims

Clerk v2 session tokens carry a nested `o` claim. The layer restores the
`org:` prefix on roles such as `org:admin` and reconstructs custom permissions
such as `org:invoices:create` from `fea`, `o.per` and `o.fpm`. Missing or
malformed permission compression grants no permissions. The nested claim
takes precedence over legacy v1 flat organization claims; the verifier never
combines the two permission sets.

Check `ClerkAuth` against the requested organization and operation on the
server. Use the same `org:<role>` and `org:<feature>:<permission>` strings
in rendering gates.

## Cloudflare Workers

Build the browser SPA without `worker`. In a **separate Worker package**,
enable `worker` instead of enabling `server` directly:

```toml
[dependencies]
dioxus-clerk = { version = "0.9", features = ["worker"] }
axum = { version = "0.8", default-features = false, features = ["json"] }
worker = { version = "0.8", features = ["http", "axum"] }
```

Read `CLERK_SECRET_KEY` from the Worker secret binding and pass it to
`ClerkAuthLayer::new`. This feature enables `server`, replaces the browser
client on wasm32 and fetches the JWKS through the Workers `fetch` API via
`tower-worker-fetch`. Its `Send` futures rely on single-threaded Workers;
threaded wasm is unsupported.

The [demo Worker](https://github.com/sagikazarmark/dioxus-clerk/blob/main/demo/worker/src/lib.rs)
serves explicit `/api/*` routes alongside static SPA assets. Follow the
[local Worker instructions](https://github.com/sagikazarmark/dioxus-clerk/blob/main/demo/README.md#cloudflare)
to try the cookie and bearer requests without native Dioxus server functions.
