{
  config,
  lib,
  pkgs,
  ...
}:

let
  cwd = "${config.git.root}/demo";
in
{
  cachix.pull = [ "sagikazarmark-ci" ];
  dotenv.enable = true;

  env = {
    # ChromeDriver otherwise prefers a system browser, which can be a different major version.
    WASM_BINDGEN_TEST_WEBDRIVER_JSON = pkgs.writeText "webdriver.json" (
      builtins.toJSON (
        lib.recursiveUpdate (builtins.fromJSON (builtins.readFile ./webdriver.json)) {
          "goog:chromeOptions".binary = config.browsers.chrome.executable;
        }
      )
    );
    # Required by arborium
    CC_wasm32_unknown_unknown = "${pkgs.llvmPackages.clang-unwrapped}/bin/clang";

    CF_SEND_TELEMETRY = "false";
    WRANGLER_SEND_METRICS = "false";

    # worker-build otherwise downloads its own tools during the build.
    WASM_BINDGEN_BIN = lib.getExe' config.languages.rust.wasm.wasm-bindgen.package "wasm-bindgen";
    WASM_OPT_BIN = lib.getExe' config.languages.rust.wasm.wasm-opt.package "wasm-opt";
    ESBUILD_BIN = lib.getExe config.worker-build.esbuild.package;
  };

  packages = with pkgs; [
    just
    actionlint
    jq

    cargo-audit
    cargo-deny
    cargo-release
    cargo-watch
  ];

  browsers.chrome.enable = true;

  languages.rust = {
    enable = true;
    channel = "stable";
    lld.enable = true;
    wasm = {
      enable = true;
      cargoLock = ./Cargo.lock;
      wasm-bindgen-test-runner.enable = true;
    };
  };

  languages.javascript = {
    enable = true;
    npm.enable = true;
  };

  dioxus = {
    enable = true;
    cargoLock = ./demo/Cargo.lock;
  };

  worker-build = {
    enable = true;
    cargoLock = ./demo/Cargo.lock;
  };

  tasks."demo:assets" = {
    inherit cwd;
    description = "Build the demo's stylesheet";
    exec = "just build-assets";
  };

  processes = {
    "demo:assets" = {
      inherit cwd;
      after = [ "demo:assets" ];
      exec = "just watch-assets";
    };

    "demo:serve" = {
      inherit cwd;
      after = [ "devenv:processes:demo:assets@started" ];
      ports.http.allocate = 8080;
      exec = "just serve --port ${toString config.processes."demo:serve".ports.http.value}";
    };
  };

  outputs.demo = import ./demo/default.nix { inherit config pkgs; };
}
