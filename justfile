set lazy
set default-list
set ignore-comments

# The demo app: `just demo <recipe>`, or `just <recipe>` in demo/.
mod demo

# Run the CI jobs.
ci: ci-lib demo::ci

# Check the library.
ci-lib: check-workflows fmt clippy test browser doc audit deny

# Check formatting.
fmt:
    cargo fmt --all --check

# Run clippy.
clippy:
    cargo clippy --workspace --all-targets --all-features --locked -- --deny warnings
    cargo clippy --target wasm32-unknown-unknown --all-targets --locked -- --deny warnings
    cargo clippy --target wasm32-unknown-unknown --lib --features worker --locked -- --deny warnings

# Run the native test suite.
test:
    cargo test --workspace --all-features --locked

# Build the browser client and run the wasm-bindgen tests in headless Chrome.
browser:
    cargo build --target wasm32-unknown-unknown --locked
    CHROMEDRIVER="$(command -v chromedriver)" cargo test --target wasm32-unknown-unknown --tests --locked

# Build the documentation.
[env("RUSTDOCFLAGS", "--deny warnings")]
doc:
    cargo doc --features server,testing --no-deps --locked
    cargo doc --target wasm32-unknown-unknown --features server,testing --no-deps --locked

# Audit Cargo.lock for vulnerable crates.
audit:
    cargo audit

# Check dependency advisories, bans, licenses and sources.
deny:
    cargo deny --workspace --all-features --locked check

# Validate GitHub Actions workflows.
check-workflows:
    actionlint .github/workflows/*.yaml
