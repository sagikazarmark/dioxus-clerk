# dioxus-clerk demo

**Sign in with [dioxus-clerk](../README.md) and see what changes in the browser and on the server.**

Explore the gallery without setting up a Clerk application. To try the
account controls and verified requests, sign in to the demo.

[Live demo](https://clerk-demo.dioxus.cc/) · [Project](../README.md) · [Documentation](../docs/README.md) · [API reference](https://docs.rs/dioxus-clerk)

## Try it

1. Open [Minimal controls](https://clerk-demo.dioxus.cc/minimal) and select **Sign in**.
2. Complete sign-in. Return to the minimal example to see the account menu and **Sign out** in place of the sign-in button.
3. Open [Server requests](https://clerk-demo.dioxus.cc/server). Select **Load counter (cookie auth)**, then **Call /api/whoami (bearer)** to see two ways the server recognizes your session.
4. [Sign out](https://clerk-demo.dioxus.cc/minimal) and revisit the example to see the signed-out controls.

See the demo's [privacy policy](https://clerk-demo.dioxus.cc/privacy) and
[terms of service](https://clerk-demo.dioxus.cc/terms).

## Examples

### Sign-in and account controls

| Example | What to try | Source |
|---|---|---|
| [Minimal controls](https://clerk-demo.dioxus.cc/minimal) | Compare the controls before and after sign-in | [Rust](src/examples/minimal.rs) |
| [Buttons](https://clerk-demo.dioxus.cc/buttons) | Compare opening a modal with following a redirect | [Rust](src/examples/buttons.rs) |
| [Sign in](https://clerk-demo.dioxus.cc/sign-in) | Follow the sign-in flow inside the page | [Rust](src/examples/embedded_signin.rs) |
| [Sign up](https://clerk-demo.dioxus.cc/sign-up) | See how the embedded registration form handles navigation | [Rust](src/examples/embedded_signup.rs) |
| [Profile](https://clerk-demo.dioxus.cc/profile) | Compare the account menu with a full profile page | [Menu](src/examples/profile_button.rs) · [Profile](src/examples/profile_embedded.rs) |
| [Organizations](https://clerk-demo.dioxus.cc/organizations) | Switch organizations and check which actions your role allows | [Switcher](src/examples/org_switcher.rs) · [Roles](src/examples/org_protect.rs) |
| [Waitlist](https://clerk-demo.dioxus.cc/waitlist) | See the enrollment widget for restricted sign-ups | [Rust](src/examples/waitlist.rs) |

### Session state and verification

| Example | What to try | Source |
|---|---|---|
| [Gating](https://clerk-demo.dioxus.cc/gating) | Compare what appears while Clerk loads and after sign-in | [Rust](src/examples/gating.rs) |
| [Session tasks](https://clerk-demo.dioxus.cc/session-tasks) | See how a pending task affects access | [Rust](src/examples/session_tasks.rs) |
| [Reverification](https://clerk-demo.dioxus.cc/reverification) | Try an action that can require a fresh authentication factor | [Rust](src/examples/reverification.rs) |
| [Hooks](https://clerk-demo.dioxus.cc/hooks) | Inspect your current user and session | [Rust](src/examples/hooks.rs) |
| [Imperative actions](https://clerk-demo.dioxus.cc/imperative) | Trigger Clerk actions from custom controls | [Rust](src/examples/imperative.rs) |
| [Errors](https://clerk-demo.dioxus.cc/errors) | Inspect and clear a recoverable error | [Rust](src/examples/errors.rs) |
| [Server requests](https://clerk-demo.dioxus.cc/server) | Compare cookie and bearer authentication | [Rust](src/examples/server_call.rs) |

## Run locally

Install [devenv](https://devenv.sh/getting-started/) and set the
[two test keys](#configuration) in `.env` at the repository root.
From that directory, run:

```bash
devenv up demo:serve
```

Open `/minimal` at the address in the server log. The native fullstack
server uses the first available port starting at 8080.

### Without devenv

Install Rust with `wasm32-unknown-unknown`, a wasm-capable Clang, Node.js,
npm, Just, Dioxus CLI and wasm-bindgen CLI. Export both keys in your shell.
From the repository root, run `just demo build-assets` and then `just demo serve`.
For live CSS changes, run `just demo watch-assets` in another terminal.

### Cloudflare

To try the hosted app's server mode locally, put the same `CLERK_SECRET_KEY`
in `demo/.dev.vars`. Enter `devenv shell` at the repository root and run:

```bash
cd demo
npm ci --ignore-scripts
just build
npm exec -- cf dev
```

Open `/server` at the address printed by the Cloudflare CLI.

## Configuration

Get both keys from the same **development** instance in the
[Clerk Dashboard](https://dashboard.clerk.com/). Use [`.env.dist`](../.env.dist)
as a template for the root `.env`. Move any settings from an older `demo/.env`
to this file.

| Variable | Required | Description |
|---|---|---|
| `CLERK_PUBLISHABLE_KEY` | All builds | Public key compiled into the app. Rebuild after changing it. |
| `CLERK_SECRET_KEY` | Server only | The native server reads the environment at startup. The local Worker reads a secret binding from `demo/.dev.vars`. |

Organizations and the waitlist need their corresponding Dashboard settings.
If a widget is empty, follow the setup link on its page.

## How it works

The [router](src/app.rs) shares one `ClerkProvider` across the gallery and
keeps sign-in and sign-up callbacks inside their respective widgets. The
[native server](src/server_api.rs) supports server rendering and Dioxus
server functions. The hosted app renders in the browser and calls explicit
[`/api/*` Worker routes](worker/src/lib.rs) instead.

## Further reading

- [Add Clerk to a Dioxus app](../README.md#quick-start)
- [Verify a session on the server](../docs/fullstack.md)
