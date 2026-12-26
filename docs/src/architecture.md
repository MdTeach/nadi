# Data path

Nadi is a Rust core with a thin Swift app on top. Swift owns Bluetooth and the screen. Rust owns every byte's meaning and every formula.

```text
strap ──Bluetooth──▶ radio (Swift) ──raw bytes──▶ core (Rust) ──snapshot──▶ screen (Swift)
```

## Layers

| Layer | Language | Responsibility |
|---|---|---|
| Core | Rust | Packet decoding, heart-rate smoothing, HRV, the capture format. No I/O. |
| Binding | UniFFI | Generates the Swift interface to the core. |
| App | Swift | Scanning, connecting, subscribing, writing captures, and drawing the screen. |

## The boundary

The app never interprets a packet. It hands each characteristic value to the core unchanged, together with the phone's clock at arrival.

The core answers with a snapshot:

| Field | Meaning |
|---|---|
| Heart rate | Smoothed value in bpm. See [Heart rate](metrics/heart-rate.md). |
| HRV | Present once enough clean beats have arrived. See [Heart rate variability](metrics/hrv.md). |

Bytes that are not a valid packet produce no snapshot.

The core keeps one session of state per connection. A new session starts on every disconnect, so readings from one connection never leak into the next.

## Why this split

- The core runs and is tested on a Mac, with no phone or strap.
- The same core can back a command-line tool for cross-checking against another device's export.
- iOS offers Bluetooth only through Apple's own framework, so the radio stays in Swift.

## Not built yet

- **Storage.** Raw packets are written to a [capture file](protocol/capture.md) per connection. There is no database, and derived values are not stored.
- **A state machine for the connection.** Scan, connect and subscribe are plain callbacks today. The custom channel needs strict ordering and will need one.
