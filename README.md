<p align="center">
  <img src="docs/assets/banner.svg" alt="Nadi. Liquid fitness tracking." width="720">
</p>

**Nadi** (नाडी, "pulse") is a fitness tracker app you can reshape. A small, tested core reads your strap. The metrics and screens above it are meant to be rewritten, by you or by an agent, to fit how you train.

It applies the solid-and-liquid idea from an [essay by Georgios Konstantopoulos](https://www.paradigm.xyz/writing/liquid-software) to fitness tracking. The full argument is in [VISION.md](VISION.md).

> Not affiliated with WHOOP or any device maker. Not a medical device: every derived number is an estimate.

## Solid and liquid

| | What it is | Who changes it |
|---|---|---|
| **Solid** | Decoding the strap's signal, the raw record, the read-only perimeter, the design system | Rarely, with tests against real captured data |
| **Liquid** | Metrics, scores, dashboards, experiments | You, as often as you like |

## Status

Early. What exists today:

- A Rust core that parses standard Bluetooth heart-rate packets, smooths heart rate and computes heart rate variability (RMSSD and SDNN).
- A SwiftUI app that scans for a strap, connects and shows live heart rate, a short chart, HRV and battery.

It builds and its tests pass, but it has not yet been run against a real strap.

What does not exist yet:

- Reading the strap's stored history over its own protocol.
- Local storage of the raw record.
- Sleep, strain and recovery.
- The liquid layer: user-defined metrics and screens.

The first target device is the WHOOP 4.0.

## Layout

- `crates/nadi`: the Rust core. Packet decoding, heart-rate smoothing, HRV.
- `swift/nadi-sdk`: a Swift package wrapping the Rust core through UniFFI.
- `swift/Nadi`: the SwiftUI app. Bluetooth lives here.
- `scripts/`: builds the Rust core into the Swift package.

## Building

Needs Rust with the iOS targets, Xcode and `just`.

```sh
rustup target add aarch64-apple-ios aarch64-apple-ios-sim
just swift
open swift/Nadi.xcodeproj
```

`just swift` generates the binding and XCFramework the Swift package needs; both are gitignored. After that, the Xcode scheme rebuilds the Rust core on every Run.

To sign with your own team, copy `swift/Config/Signing.xcconfig.example` to `swift/Config/Signing.xcconfig` and fill it in; that file is gitignored. Bluetooth does not work in the simulator, so run on a phone.

## Tests

```sh
just test        # Rust unit tests
just swift-test  # Swift tests across the UniFFI bridge
```

## Brand

Name, colours, type and logo rules are in [BRAND.md](BRAND.md).

## Licence

Licensed under either of [Apache License, Version 2.0](LICENSE-APACHE) or [MIT licence](LICENSE-MIT), at your option.

Unless you explicitly state otherwise, any contribution intentionally submitted for inclusion in this work by you, as defined in the Apache-2.0 licence, shall be dual licensed as above, without any additional terms or conditions.
