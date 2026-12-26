# About Nadi

Nadi (नाडी, "pulse") is a fitness tracker app you can reshape. It reads a strap directly over Bluetooth, keeps the raw signal on your device, and computes every metric with formulas you can read and change.

A fitness tracker is a sensor you wear and an app you cannot change. The sensor is good. The app decides which metrics exist and how they are scored. Nadi keeps the sensor and opens up the app.

## Solid and liquid

The design follows one split, taken from an [essay by Georgios Konstantopoulos](https://www.paradigm.xyz/writing/liquid-software).

| Layer | Contains | Changes |
|---|---|---|
| **Solid** | Decoding the strap's bytes, the stored raw record, the read-only perimeter | Rarely, with tests against frames captured from real hardware |
| **Liquid** | Metrics, scores, screens, experiments | As often as you like, replayed over recorded data before it replaces what was there |

## Principles

1. **Raw first.** Keep the signal; derive everything else.
2. **Read-only by default.** Nadi listens to the strap. Commands that erase, reboot or reflash it are never sent.
3. **Every score shows its working.** No number without the formula behind it.
4. **New metrics replay on old data.** History is the test suite.
5. **Yours to change.** If you can describe it, you should be able to have it.

## Scope

- One strap for now: the WHOOP 4.0.
- Not a way around a subscription, and not a medical device. Every derived number is an estimate.
- Not affiliated with WHOOP or any device maker.
- It reads a strap you own and breaks into nothing. See [Reading, not hacking](whoop4/reading-not-hacking.md).

## About this book

This book is Nadi's specification and lab notebook. It records what the strap sends, how Nadi decodes it, and the formula behind each metric. [Conventions](conventions.md) covers the units and notation used throughout.
