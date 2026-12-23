# dioxus-clerk

[![CI](https://img.shields.io/github/actions/workflow/status/sagikazarmark/dioxus-clerk/ci.yaml?style=flat-square&label=CI)](https://github.com/sagikazarmark/dioxus-clerk/actions/workflows/ci.yaml)
[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/sagikazarmark/dioxus-clerk/badge?style=flat-square)](https://securityscorecards.dev/viewer/?uri=github.com/sagikazarmark/dioxus-clerk)
[![crates.io](https://img.shields.io/crates/v/dioxus-clerk?style=flat-square)](https://crates.io/crates/dioxus-clerk)
[![docs.rs](https://img.shields.io/docsrs/dioxus-clerk?style=flat-square)](https://docs.rs/dioxus-clerk)
[![Rust version](https://img.shields.io/crates/msrv/dioxus-clerk?style=flat-square)](https://crates.io/crates/dioxus-clerk)

**Add [Clerk](https://clerk.com) sign-in and session verification to [Dioxus](https://dioxuslabs.com) web and fullstack apps.**

Mount Clerk’s prebuilt UI in the browser or build your own controls with
reactive Rust hooks. In a fullstack app, render the signed-in page from a
verified session before clerk-js finishes loading.

[Live demo](https://clerk-demo.dioxus.cc/) · [Examples](demo/src/examples/) · [Documentation](docs/README.md) · [API reference](https://docs.rs/dioxus-clerk)

## Features

- 🔑 **Sign-in and accounts** — Embed sign-in, sign-up, profile, organization and waitlist widgets.
- 🧭 **Auth-aware UI** — Show content or redirect visitors as the user, session or organization changes.
- 🛡️ **Session verification** — Read verified identities in Dioxus server functions and Axum handlers.
- ⚡ **Server-side rendering** — Hydrate from an auth snapshot without flashing signed-out content.
- 🔐 **Sensitive actions** — Prompt for reverification and guide users through MFA setup.
- 🧪 **Offline testing** — Exercise your application with locally issued sessions and no Clerk credentials.

## Quick start

For a browser-only app, install Rust 1.93 or later and the Dioxus 0.7 CLI
(`dx`). Create an application in the Clerk dashboard and copy its
[publishable key](https://clerk.com/docs/guides/development/clerk-environment-variables#clerk-publishable-and-secret-keys)
(`pk_test_…`). Never put a secret key (`sk_…`) in a browser build.

```bash
rustup target add wasm32-unknown-unknown
cargo new clerk-web
cd clerk-web
cargo add dioxus@0.7.10 --features web
cargo add dioxus-clerk@0.9
```

Replace `src/main.rs` with:

```rust
use dioxus::prelude::*;
use dioxus_clerk::prelude::*;

fn main() {
    dioxus::launch(App);
}

#[component]
fn App() -> Element {
    rsx! {
        ClerkProvider {
            publishable_key: env!("CLERK_PUBLISHABLE_KEY"),
            ClerkLoading { p { "Checking session…" } }
            ClerkFailed { p { "Auth failed to initialize." } }
            SignedOut { SignInButton { mode: AuthButtonMode::Modal } }
            SignedIn {
                UserButton {}
                SignOutButton {}
            }
        }
    }
}
```

Replace the example value before running `dx`. `env!` reads it at build time.

```bash
export CLERK_PUBLISHABLE_KEY='pk_test_replace_with_your_publishable_key'
dx serve --platform web
```

Open the local URL printed by `dx`. Choose **Sign in** to open the modal.
After signing in, you should see the account menu and **Sign out** button.
Mount just one `ClerkProvider` at the app or route-layout root.

For a backend, keep the same provider and follow the
[native fullstack](docs/fullstack.md#native-dioxus-fullstack) or
[Cloudflare Worker](docs/fullstack.md#cloudflare-workers) setup.

## Examples

Try the [minimal controls](https://clerk-demo.dioxus.cc/minimal) or the
[server requests](https://clerk-demo.dioxus.cc/server) in the live gallery.
Each page shows the [source](demo/src/examples/) alongside the running component.
The hosted app uses a static SPA and Worker API routes.

To run the native fullstack demo with [devenv](https://devenv.sh/), start at
the repository root. Set both Clerk test keys in `.env` before starting:

```bash
cp .env.dist .env
# Fill in CLERK_PUBLISHABLE_KEY and CLERK_SECRET_KEY in .env.
devenv up demo:serve
```

Open `/minimal` at the address printed by the server. See the
[demo instructions](demo/README.md) for running without devenv or with a Worker.

## Documentation

| I want to… | Start here |
|---|---|
| Configure keys, routing, scripts or CSP | [Provider configuration](docs/configuration.md) |
| Protect a server function or Axum route | [Fullstack authentication](docs/fullstack.md) |
| Handle hydration, loading, failures and permissions | [Auth lifecycle](docs/auth-lifecycle.md) |
| Request a token, require reverification or set up MFA | [Actions and session tasks](docs/recipes.md) |
| Port React components and hooks | [Migrating from Clerk React](docs/react-migration.md) |
| Test my application or sign-in flow | [Testing](docs/testing.md) |

Browse the [documentation index](docs/README.md) or the versioned guides
under [`dioxus_clerk::guides`](https://docs.rs/dioxus-clerk/latest/dioxus_clerk/guides/).

## Feature flags

| Feature | Default | Description |
|---|:---:|---|
| None | ✅ | Components, hooks, rendering gates, CSP helpers and browser consumption of the SSR seed. |
| `server` | | Native Axum middleware, extractors, server-function context readers and SSR helpers. |
| `worker` | | Enables `server` with Workers `fetch`. On wasm32 this replaces the browser client. |
| `testing` | | Local test tokens. Enable only in `[dev-dependencies]`; add `server` to test the layer. |

There are no default flags to disable. Build the browser and Worker separately:
enabling `worker` in the browser build disables clerk-js integration.

## Platform support

| Platform | Support | Notes |
|---|---|---|
| Browser (`wasm32-unknown-unknown`) | Supported | Requires JavaScript and access to Clerk. Headless Chrome tests exercise the lifecycle and widgets with a fake `window.Clerk`. |
| Native server | Supported | Integration tests cover verification and SSR. Browser actions run after hydration. |
| Cloudflare Workers | Supported | The live demo uses the single-threaded Worker runtime. Threaded wasm is unsupported. |

## Compatibility

| Dependency | Supported version |
|---|---|
| Dioxus | `0.7.10` or later in the `0.7` series |
| Axum | `0.8` |
| Browser bundles | clerk-js `6` and `@clerk/ui` `1` |

The server reads Clerk v2 and legacy v1 organization claims. The Rust API
uses Dioxus signals and typed options; it is not a React compatibility layer.

## Testing

For a native server package, add the following to `Cargo.toml`:

```toml
[dev-dependencies]
dioxus-clerk = { version = "0.9", features = ["server", "testing"] }
```

Create a local issuer with `let clerk = dioxus_clerk::testing::TestClerk::new()?;`.
Pass `clerk.layer()?` to your router and send `clerk.cookie("user_2abc")?`
as the request’s `Cookie` header.
See the [testing guide](docs/testing.md) for custom claims, SSR and Playwright.

## Security considerations

- Keep `CLERK_SECRET_KEY` in the server environment or a Worker secret binding.
  Use the publishable key from the same instance for `ClerkProvider`.
- `ClerkAuthLayer` verifies session signatures and timestamps and requires a
  session ID by default. It **forwards even unauthenticated requests**. Require
  `current_auth()?` or a `ClerkAuth` extractor and authorize the requested
  operation on the server. `Protect` only controls rendering.
- Issuer, audience and authorized-party restrictions are opt-in. Verification
  uses cached signing keys, so a revoked session’s token can remain valid until
  expiry. See [Configure verification](docs/fullstack.md#configure-verification).

## Related projects

| Project | Description |
|---|---|
| [`jwk-simple`](https://docs.rs/jwk-simple) | Selects Clerk signing keys from the JSON Web Key Set for server verification. |
| [Partyline](https://github.com/sagikazarmark/partyline/blob/main/docs/how-to/authenticate-with-clerk.md) | Supply a Clerk session token when opening a WebSocket and verify it in the Worker’s upgrade handler. |

## License

Licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <https://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or <https://opensource.org/licenses/MIT>)

at your option.

### Contribution

Unless you explicitly state otherwise, any contribution intentionally submitted
for inclusion in the work by you, as defined in the Apache-2.0 license, shall be
dual licensed as above, without any additional terms or conditions.
