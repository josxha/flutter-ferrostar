#!/usr/bin/env bash
# Builds the WebAssembly module and its JavaScript glue into lib/assets/, which
# is not in git.
set -euo pipefail
cd "$(dirname "$0")/../packages/ferrostar"

# The version of wasm-bindgen in rust/Cargo.toml.
version=$(sed -n 's/^wasm-bindgen = "=\(.*\)"/\1/p' rust/Cargo.toml)
if [[ "$(wasm-bindgen --version)" != "wasm-bindgen $version" ]]; then
  echo "Run: cargo install wasm-bindgen-cli --version $version --locked" >&2
  exit 1
fi

target=${CARGO_TARGET_DIR:-$PWD/rust/target}
# Keep the paths of this computer out of the module.
export RUSTFLAGS="--remap-path-prefix=${CARGO_HOME:-$HOME/.cargo}=/cargo --remap-path-prefix=$PWD=/ferrostar"
# wasm-bindgen reads the target features, which `strip = true` removes.
export CARGO_PROFILE_RELEASE_STRIP=debuginfo
(cd rust && cargo build --release --locked --target wasm32-unknown-unknown)
wasm-bindgen --target web --out-dir lib/assets --no-typescript \
  --remove-name-section --remove-producers-section \
  "$target/wasm32-unknown-unknown/release/ferrostar_dart.wasm"
