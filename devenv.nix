{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [ ./demo/_devenv.nix ];

  dotenv.enable = true;

  browsers.chrome.enable = true;

  # ChromeDriver otherwise prefers a system browser, which can be a different major version.
  env.WASM_BINDGEN_TEST_WEBDRIVER_JSON = pkgs.writeText "webdriver.json" (
    builtins.toJSON (
      lib.recursiveUpdate (builtins.fromJSON (builtins.readFile ./webdriver.json)) {
        "goog:chromeOptions".binary = config.browsers.chrome.executable;
      }
    )
  );

  # Required by arborium
  env.CC_wasm32_unknown_unknown = "${pkgs.llvmPackages.clang-unwrapped}/bin/clang";

  packages = with pkgs; [
    just
    jq

    cargo-audit
    cargo-deny
    cargo-release
    cargo-watch
  ];

  languages = {
    rust = {
      enable = true;
      channel = "stable";
      lld.enable = true;
      wasm = {
        enable = true;
        cargoLock = ./Cargo.lock;
        wasm-bindgen-test-runner.enable = true;
      };
    };
  };
}
