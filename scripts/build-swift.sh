#!/bin/sh
# Builds the Rust core into the pieces the Swift package in swift/nadi-sdk needs:
# an XCFramework holding one static library per platform, and the generated Swift binding.
#
# Pass "phone", "sim", or "test" to skip building irrelevant slices.
# Calling this script without arguments builds everything.

set -eu

cd "$(dirname "$0")/.."

want_phone=0
want_sim=0
case "${1:-}" in
  "")
    want_phone=1
    want_sim=1
    ;;
  phone)
    want_phone=1
    ;;
  sim)
    want_sim=1
    ;;
  test)
    ;;
  *)
    echo "usage: $0 [phone|sim|test]" >&2
    exit 2
    ;;
esac

package="swift/nadi-sdk"
framework="$package/Frameworks/nadi.xcframework"
headers="target/swift-headers"
rm -rf "$headers"
mkdir -p "$headers" "$package/Sources"

build_slice() {
  cargo build -p nadi --lib "$@"
}

# UniFFI derives the bindings from the host library; the Swift unit tests link it too.
host_lib="target/debug/libnadi.a"
build_slice

phone_lib="target/aarch64-apple-ios/release/libnadi.a"
if [ "$want_phone" -eq 1 ] || [ ! -f "$phone_lib" ]; then
  build_slice --release --target aarch64-apple-ios
fi

sim_lib="target/aarch64-apple-ios-sim/debug/libnadi.a"
if [ "$want_sim" -eq 1 ] || [ ! -f "$sim_lib" ]; then
  build_slice --target aarch64-apple-ios-sim
fi

cargo run -p uniffi-bindgen --bin uniffi-bindgen-swift -- \
  --headers \
  --module-name nadiFFI \
  --modulemap \
  --modulemap-filename=module.modulemap \
  --swift-sources \
  "$host_lib" \
  "$headers"

rm -rf "$framework"
xcodebuild -create-xcframework \
  -library "$host_lib" \
  -headers "$headers" \
  -library "$phone_lib" \
  -headers "$headers" \
  -library "$sim_lib" \
  -headers "$headers" \
  -output "$framework"

cp "$headers/nadi.swift" "$package/Sources/nadi.swift"
