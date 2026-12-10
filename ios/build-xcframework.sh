#!/usr/bin/env bash
# Builds the Rust library for iOS and packages it for the app:
#
#   ios/WordrCore/Sources/WordrCore/wordr.swift   Swift bindings (UniFFI)
#   ios/WordrCore/WordrFFI.xcframework            the library, for iPhones
#                                                 and the simulator
#
# Run from the repository root after any change to src/ or words/. Needs
# Xcode and the Rust targets aarch64-apple-ios and aarch64-apple-ios-sim.
# Both outputs are generated, so they are not committed.
set -euo pipefail

cd "$(dirname "$0")/.."
PKG=ios/WordrCore
GEN=target/uniffi-swift

# 1. Swift bindings, read from a library built for this Mac
cargo build --locked --release --lib
cargo run --locked --release --features bindgen --bin uniffi-bindgen -- \
    generate --library target/release/libwordr.dylib \
    --language swift --out-dir "$GEN"

# 2. The library for iPhones and for the simulator (Apple Silicon Macs)
for target in aarch64-apple-ios aarch64-apple-ios-sim; do
    cargo build --locked --release --lib --target "$target"
done

# 3. The C header and module map Swift imports as wordrFFI
HEADERS="$GEN/headers"
rm -rf "$HEADERS"
mkdir -p "$HEADERS"
cp "$GEN/wordrFFI.h" "$HEADERS/"
cp "$GEN/wordrFFI.modulemap" "$HEADERS/module.modulemap"

rm -rf "$PKG/WordrFFI.xcframework"
xcodebuild -create-xcframework \
    -library target/aarch64-apple-ios/release/libwordr.a \
    -headers "$HEADERS" \
    -library target/aarch64-apple-ios-sim/release/libwordr.a \
    -headers "$HEADERS" \
    -output "$PKG/WordrFFI.xcframework"

mkdir -p "$PKG/Sources/WordrCore"
cp "$GEN/wordr.swift" "$PKG/Sources/WordrCore/wordr.swift"
echo "Built $PKG"
