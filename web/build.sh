#!/usr/bin/env bash
# Builds the Rust core as WebAssembly for the page: writes web/pkg/.
# Needs the wasm32-unknown-unknown target and wasm-bindgen-cli at the
# version in Cargo.toml (cargo install wasm-bindgen-cli --version X --locked).
# Then serve web/ (python3 -m http.server 8080 -d web) and open
# http://localhost:8080.
set -euo pipefail
cd "$(dirname "$0")/.."
cargo build --locked --profile web --lib --target wasm32-unknown-unknown
wasm-bindgen --target web --no-typescript --out-dir web/pkg \
    target/wasm32-unknown-unknown/web/wordr.wasm
ls -l web/pkg
