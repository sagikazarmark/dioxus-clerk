{ config, pkgs }:

let
  common = {
    src = pkgs.lib.fileset.toSource {
      root = ../.;
      fileset = pkgs.lib.fileset.unions [
        ../Cargo.lock
        ../Cargo.toml
        ../README.md
        ../build.rs
        ./Cargo.lock
        ./Cargo.toml
        ./Dioxus.toml
        ./README.md
        ./build.rs
        ./package-lock.json
        ./package.json
        ./index.html
        ./src
        ./style.css
        ./worker/Cargo.toml
        ./worker/src
        ../docs
        ../src
      ];
    };
    env = {
      CC_wasm32_unknown_unknown = "${pkgs.llvmPackages.clang-unwrapped}/bin/clang";
      CLERK_PUBLISHABLE_KEY = config.env.CLERK_PUBLISHABLE_KEY or "pk_test_dummy";
    };
    cargoRoot = "demo";
  };
  modules = pkgs.importNpmLock.buildNodeModules {
    npmRoot = ./.;
    inherit (pkgs) nodejs;
    derivationArgs.npmFlags = [ "--ignore-scripts" ];
  };
  web = config.dioxus.import ./. (common // {
    buildAndTestSubdir = "demo";
    dxFlags = [ "--locked" "--debug-symbols" "false" ];
    preBuild = ''
      pushd demo
      ln -s ${modules}/node_modules node_modules
      node_modules/.bin/tailwindcss -i style.css -o assets/style.css --minify
      popd
    '';
  });
  worker = config.worker-build.import ./. (common // {
    buildAndTestSubdir = "demo/worker";
  });
in
pkgs.runCommand "demo" { } ''
  mkdir -p "$out/worker"
  cp -R ${web}/public "$out/public"
  cp ${worker}/index.js ${worker}/index_bg.wasm "$out/worker/"
''
