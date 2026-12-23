{ config, lib, ... }:

let
  cwd = "${config.git.root}/demo";
in
{
  env = {
    CF_SEND_TELEMETRY = "false";
    WRANGLER_SEND_METRICS = "false";

    # worker-build otherwise downloads its own tools during the build.
    WASM_BINDGEN_BIN = lib.getExe' config.languages.rust.wasm.wasm-bindgen.package "wasm-bindgen";
    WASM_OPT_BIN = lib.getExe' config.languages.rust.wasm.wasm-opt.package "wasm-opt";
    ESBUILD_BIN = lib.getExe config.worker-build.esbuild.package;
  };

  dioxus = {
    enable = true;

    cargoLock = ./Cargo.lock;
  };

  worker-build = {
    enable = true;

    cargoLock = ./Cargo.lock;
  };

  languages.javascript = {
    enable = true;

    npm.enable = true;
  };

  tasks = {
    "demo:assets" = {
      inherit cwd;

      description = "Build the demo's stylesheet";
      exec = "just build-assets";
    };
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
}
