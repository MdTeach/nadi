# List the available recipes
default:
  @just --list

# Run the Rust unit tests
test:
  cargo test --workspace

# Lint the Rust code
lint:
  cargo clippy --workspace --all-targets -- -D warnings

# Build the Swift SDK package (every slice)
swift:
  ./scripts/build-swift.sh

# Refresh the Swift SDK for simulator development only
swift-sim:
  ./scripts/build-swift.sh sim

# Build the host library and run the Swift SDK unit tests
swift-test:
  ./scripts/build-swift.sh test
  swift test --package-path swift/nadi-sdk

# Serve the docs book locally and open it in a browser
docs:
  mdbook serve docs --open

# Build the docs book into docs/book
docs-build:
  mdbook build docs
