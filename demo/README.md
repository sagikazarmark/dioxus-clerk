# demo

A single deployable Dioxus app that showcases the library **feature by feature** and doubles as a docs-by-example gallery. Feature pages mount a real component next to the exact source that produced it, so the snippet you read is the code that runs. All pages share one `ClerkProvider`, one router layout, and one Tailwind/DaisyUI setup.

The demo has two supported server modes:

- Native Dioxus fullstack with Axum, SSR, and Dioxus server functions.
- Cloudflare Workers as a static SPA plus explicit `/api/*` Worker routes.

## Structure

| Directory | Role |
| --- | --- |
| `src/examples{.rs,/...}` | Small, pure components, one per feature. Mounted live *and* rendered as the on-page snippet. |
| `src/pages{.rs,/...}` | Route components grouped by navigation section: prose, docs links, setup callouts, and example source via `code!`. |
| `src/app.rs` | Router (`Route`), the single `ClerkProvider`, and the header + grouped sidebar shell. |
| `src/components{.rs,/...}` | Shared gallery presentation plus Clerk-specific setup and loading helpers. |
| `src/server_api.rs` | The `/server` page's backend: a cookie-verified server fn and a bearer `/api/whoami` route. |
| `worker/src/lib.rs` | Cloudflare Worker crate; mirrors the `/api/*` routes. |

The app uses [`dioxus-code`](https://crates.io/crates/dioxus-code)'s compile-time `code!` macro for the snippets. The separate Worker crate enables `dioxus-clerk/worker` and leaves out the highlighter and Dioxus fullstack's native networking dependencies.

## Routes

| Path | Section | What it shows |
| --- | --- | --- |
| `/` | Basics | Auth-aware landing page linking to each feature |
| `/minimal` | Basics | Provider + auth buttons + signed-in/out gates |
| `/buttons` | Basics | `SignInButton`/`SignUpButton`/`SignOutButton` and `AuthButtonMode` (modal vs. redirect) |
| `/sign-in` | Components | Embedded `<SignIn />` widget (path routing) |
| `/sign-up` | Components | Embedded `<SignUp />` widget (path routing) |
| `/profile` | Components | `UserAvatar`, `UserButton`, and inline `<UserProfile />` |
| `/organizations` | Components | Org switcher/list/create/profile + role-gated `Protect` ⚙️ |
| `/waitlist` | Components | `<Waitlist />` widget ⚙️ |
| `/gating` | Advanced | Gates, `ClerkLoading`/`Loaded`/`Failed`, `Protect`, redirects |
| `/session-tasks` | Advanced | Session task lifecycle and outcomes |
| `/reverification` | Advanced | Reverification for sensitive actions |
| `/hooks` | Advanced | Protected page reading `use_auth`/`use_user`/`use_session` |
| `/imperative` | Advanced | `use_clerk()` actions and awaited `try_*` variants |
| `/errors` | Advanced | `use_clerk_error` + `use_clear_clerk_error` |
| `/server` | Server | Cookie-verified server fn **and** `get_token()` → bearer `/api/whoami` |
| `/privacy` | Legal | Demo privacy policy |
| `/terms` | Legal | Demo terms of service |

⚙️ = needs Clerk Dashboard configuration; each such page carries a callout linking the relevant setting and docs, and degrades to the widget's empty state when unconfigured.

The demo also accepts Clerk-owned child paths under `/sign-in` and `/sign-up`, such as `/sign-in/sso-callback`, so path-routed OAuth and SSO callbacks can mount the same embedded widget instead of failing route parsing.

Styled with [Tailwind CSS](https://tailwindcss.com) + [DaisyUI](https://daisyui.com)
using the shared system light/dark demo theme.

## Prerequisites

The root [devenv](https://devenv.sh/) shell supplies Rust, `wasm32-unknown-unknown`,
a wasm-capable LLVM Clang, `just`, Node, npm, `dx`, `wasm-bindgen` and `worker-build`.
The demo recipes install Tailwind, daisyUI, the Cloudflare CLI and Wrangler from
`package-lock.json`.

For a live demo, copy the example environment at the **repository root** and
fill in your Clerk test keys. If you have an older `demo/.env`, move its Clerk
settings to the root `.env`.

```bash
cp .env.dist .env
```

| Var | When this example reads it | Notes |
| --- | --- | --- |
| `CLERK_PUBLISHABLE_KEY` | build time, via `env!` | Baked into both the wasm and server binaries; keep it consistent across the two halves. |
| `CLERK_SECRET_KEY` | runtime, server only | The native server reads the environment; the Worker reads a Cloudflare secret binding. |

## Run locally

```bash
devenv up demo:serve
```

This builds the stylesheet, then starts the asset watcher and the native fullstack
server. Check the log for the first available port starting at 8080.

Without devenv, install the equivalent tools and export both Clerk variables.
Run `just demo build-assets` from the repository root, then `just demo watch-assets`
and `just demo serve` in separate terminals. The serve recipe selects `fullstack-web`
so the browser calls the native server functions. The `web` build calls the Worker's
`/api/*` routes instead.

## Build and test

In the root devenv shell:

```bash
just demo test   # native tests
just demo check  # CI: native tests, fullstack client and Cloudflare build with a dummy key
just demo build  # package the SPA and Worker using your CLERK_PUBLISHABLE_KEY
```

## Cloudflare

`just demo build` writes `.cloudflare/output/v1` under `demo/`. Configure
`CLERK_SECRET_KEY` as a Worker secret for the same Clerk instance as the
publishable key. For local Worker development put the test secret in
`demo/.dev.vars`. From `demo/` in the devenv shell:

```bash
just prepare-cloudflare
npm exec -- cf dev
```

[Deploy](../.github/workflows/deploy.yaml) uses Cloudflare STS with GitHub OIDC
and the repository's `ci.deploy` scope. Set `CLERK_PUBLISHABLE_KEY` in GitHub
Actions secrets. Pushes to `main` deploy production; same-repository pull requests
from people get a named preview and a comment with the preview URL. The workflow
builds with the publishable key only.
