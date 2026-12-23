//! Behavior tests for the `CLERK_SECRET_KEY` environment constructors.
//!
//! Each case runs in a fresh process so other threads can safely read the
//! environment throughout the test.

#![cfg(all(feature = "server", not(target_arch = "wasm32")))]

use std::env;
use std::process::Command;

use dioxus_clerk::core::ClerkError;
use dioxus_clerk::server::{ClerkAuthLayer, ClerkAuthLayerConfig};

const ENV_KEY: &str = "CLERK_SECRET_KEY";
const CHILD_CASE: &str = "DIOXUS_CLERK_FROM_ENV_CASE";

fn run_case(case: &str, value: Option<&str>) {
    let mut child = Command::new(env::current_exe().unwrap());
    // This binary has one test. A stale name filter could silently run zero.
    child
        .arg("--nocapture")
        .env(CHILD_CASE, case)
        .env_remove(ENV_KEY);
    if let Some(value) = value {
        child.env(ENV_KEY, value);
    }
    let output = child.output().unwrap();
    assert!(
        output.status.success(),
        "{case} key: {}\n{}",
        output.status,
        String::from_utf8_lossy(&output.stderr)
    );
}

#[test]
fn from_env() {
    match env::var(CHILD_CASE).as_deref() {
        Err(env::VarError::NotPresent) => {
            run_case("present", Some("sk_test_from_env"));
            run_case("missing", None);
            run_case("empty", Some(""));
        }
        Ok("present") => {
            assert!(ClerkAuthLayerConfig::from_env().is_ok());
            assert!(ClerkAuthLayer::from_env().is_ok());
        }
        Ok("missing") => {
            let error = ClerkAuthLayerConfig::from_env().expect_err("missing env var must fail");
            assert!(matches!(error, ClerkError::InvalidConfig(_)));
            let error = ClerkAuthLayer::from_env().expect_err("missing env var must fail");
            assert!(
                matches!(&error, ClerkError::InvalidConfig(message) if message.contains(ENV_KEY)),
                "unexpected error: {error}"
            );
        }
        Ok("empty") => {
            let error = ClerkAuthLayer::from_env().expect_err("empty secret key must fail");
            assert!(
                matches!(&error, ClerkError::InvalidConfig(message) if message.contains("empty")),
                "unexpected error: {error}"
            );
        }
        case => panic!("unexpected test case: {case:?}"),
    }
}
