#!/bin/sh
# Rebuilds the Swift SDK package before an Xcode build, so Rust changes are picked up on Run.
# Invoked from the shared scheme's Build pre-action.

cd "$(dirname "$0")/.."

# Xcode's SDK and compiler variables break Rust cross-compiles.
export PATH="$HOME/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
unset CC CPATH DEVELOPER_DIR LD_LIBRARY_PATH LIBRARY_PATH SDKROOT TOOLCHAINS

if [ "${PLATFORM_NAME:-}" = "iphonesimulator" ]; then
  scripts/build-swift.sh sim
else
  scripts/build-swift.sh phone
fi
