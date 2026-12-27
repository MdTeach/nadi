<p align="center">
  <img src="docs/assets/banner.svg" alt="Nadi. Liquid fitness tracking." width="720">
</p>

**Nadi** (नाडी, "pulse") is a fitness tracker app you can reshape. A small, tested core reads your strap. The metrics and screens above it are meant to be rewritten, by you or by an agent, to fit how you train.

It applies the solid-and-liquid idea from an [essay by Georgios Konstantopoulos](https://www.paradigm.xyz/writing/liquid-software) to fitness tracking. The technical reference lives in [`docs/`](docs/src/README.md); run `just docs` to read it as a book.

> **WHOOP 4.0 only, for now.** No other strap is supported yet, including the WHOOP 5.0 and MG.
>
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

## Supported devices

| Device | Status |
|---|---|
| WHOOP 4.0 | The only supported strap. In development, not yet run against real hardware |
| WHOOP 5.0 / MG | Not supported |
| Other straps and watches | Not supported |

The live screen reads the standard Bluetooth heart-rate service, so another strap may happen to connect, but nothing else is built or tested for it.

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
just feed whoop4 # print live readings for a mock strap, no hardware
just sim rest    # run the app in the iOS Simulator on a mock strap
```

## Brand

Name, colours, type and logo rules are in [BRAND.md](BRAND.md).

## Licence

Licensed under either of [Apache License, Version 2.0](LICENSE-APACHE) or [MIT licence](LICENSE-MIT), at your option.

Unless you explicitly state otherwise, any contribution intentionally submitted for inclusion in this work by you, as defined in the Apache-2.0 licence, shall be dual licensed as above, without any additional terms or conditions.
