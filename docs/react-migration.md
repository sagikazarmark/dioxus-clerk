# Migrating from Clerk React

Keep your Clerk instance and publishable key. Replace the React provider with
one `ClerkProvider` at the root of your Dioxus app or route layout. The
provider loads clerk-js and its UI bundle for you. The Rust API uses Dioxus
signals, typed options and server functions; it does not run React components.

## Translate an account menu

[Clerk Core 3](https://clerk.com/docs/guides/development/upgrading/upgrade-guides/core-3)
renamed `@clerk/clerk-react` to `@clerk/react` and replaced `SignedIn`,
`SignedOut` and `Protect` with [`Show`](https://clerk.com/docs/react/reference/components/control/show).
In Dioxus, use the separate gates even when migrating new React code.

```jsx
import { Show, SignInButton, UserButton } from '@clerk/react'

function AccountMenu() {
  return (
    <>
      <Show when="signed-out">
        <SignInButton mode="modal"><button>Sign in</button></SignInButton>
      </Show>
      <Show when="signed-in"><UserButton /></Show>
    </>
  )
}
```

Render this component under `ClerkProvider`. The Rust `SignInButton` already
renders a native `<button type="button">`, so pass its contents as children.

```rust,no_run
use dioxus::prelude::*;
use dioxus_clerk::*;

#[component]
fn AccountMenu() -> Element {
    rsx! {
        SignedOut {
            SignInButton { mode: AuthButtonMode::Modal, "Sign in" }
        }
        SignedIn { UserButton {} }
    }
}
```

## Map components and hooks

Use snake_case for props and hooks. For finite choices, use enums such as
`Routing::Path` or `AuthButtonMode::Redirect` (the default button mode).
Explicit props override the same keys in `options`.

| Clerk React | `dioxus-clerk` |
|---|---|
| `<ClerkProvider publishableKey={key}>` | `ClerkProvider { publishable_key: key, ... }` |
| `SignIn`, `SignUp`, `Waitlist` | Same names. Set `fallback` for loading and `class` or `id` on the host. |
| `UserButton`, `UserProfile`, `UserAvatar` | Same names. `UserAvatar` renders an image from `use_user()`, with an optional fallback. |
| `OrganizationSwitcher`, `OrganizationList`, `CreateOrganization`, `OrganizationProfile` | Mount the corresponding widget by the same name. |
| `SignInButton`, `SignUpButton`, `SignOutButton` | Style the generated button or call `use_clerk()` actions from your own button. |
| `<Show when="signed-in">`, `<Show when="signed-out">` | `SignedIn`, `SignedOut`. Use `SignedInWhenLoaded` or `SignedOutWhenLoaded` to wait for clerk-js. |
| `<Show when={{ permission: 'org:invoices:create' }}>` | `Protect { permission: "org:invoices:create", ... }`. For a role, use `role: "org:admin"`. |
| `RedirectToSignIn`, `RedirectToSignUp` | Same names. Redirects run in the browser after clerk-js loads. |
| `ClerkLoading`, `ClerkLoaded`, `ClerkFailed` | Same names. Read `use_clerk_error()` for details. |
| `useAuth()` | `use_auth()`; call `user_id()`, `get_token().await` or `sign_out()` on the returned handle. |
| `useUser()`, `useSession()` | `use_user()`, `use_session()`; `user()` and `session()` return optional browser details. |
| `useClerk()` | `use_clerk()` returns `ClerkActions`, not the JavaScript singleton. Await `try_*` methods for local error handling. |
| `useReverification(fetcher)` | `use_reverification().guard(action).await` with an action returning `Result<T, ClerkError>`. |
| `TaskSetupMFA` | `TaskSetupMFA { redirect_url_complete: "/" }` inside a pending-aware gate. |

## Adapt behavior that differs

- **Hydration:** `is_signed_in()` can be true before `is_loaded()`. A
  server-rendered page can know the user ID before the browser supplies a
  `User`. Render from `status()` and handle missing details separately.
- **Pending sessions:** replace `useAuth({ treatPendingAsSignedOut: false })`
  with `use_auth_with_options(UseAuthOptions::new().treat_pending_as_signed_out(false))`.
  Set `treat_pending_as_signed_out: false` on the relevant gates too.
- **Authorization:** for a `Show` predicate, combine `has_role()` and
  `has_permission()` in Rust. `Protect` checks only the permission if you
  supply both. These checks require server-verified organization claims.
  There are no plan or feature gates; check entitlements on your backend.
  Always authorize sensitive operations there, even when the UI hides them.
- **Custom flows:** there are no `useSignIn()`, `useSignUp()` or
  `useOrganizationList()` resource hooks. Use mounted widgets or Clerk-hosted
  pages. For tasks other than MFA setup, route users with
  `ClerkOptions::task_urls` rather than expecting a widget for every task.
- **Server code:** replace browser token reads in server functions with
  `dioxus_clerk::server::current_auth()?` under `ClerkAuthLayer`. The layer
  records a verification outcome; it does not reject anonymous requests.
