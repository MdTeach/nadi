# Conventions

## Evidence tags

Much of what is publicly known about the strap comes from other people's reverse engineering. This book keeps that apart from what Nadi has confirmed itself. Every protocol fact and constant carries one of these tags.

| Tag | Meaning |
|---|---|
| **Verified** | Observed by Nadi on our own WHOOP 4.0. The page says what was observed and when. |
| **Spec** | Defined by a published standard, such as a Bluetooth SIG specification. |
| **Reported** | Stated by another project or write-up, not yet confirmed by Nadi. The source is named. |
| **Chosen** | A design decision made in Nadi, such as a threshold or window length. The page gives the reason. |
| **Unknown** | Not established. Listed so the gap is visible. |

A fact moves from **Reported** to **Verified** only with a captured frame or a test that shows it.

## Units and notation

| Quantity | Unit | Notes |
|---|---|---|
| Heart rate | beats per minute (bpm) | |
| R-R interval | milliseconds (ms) | Time between two successive heartbeats. After cleaning it is called an NN interval. |
| Timestamps | seconds since the Unix epoch, as `f64` | Phone clock at arrival, unless a page says otherwise. |
| Byte order | little-endian | Unless a page says otherwise. |

- Bytes are written in hex with a `0x` prefix. Bit 0 is the least significant bit.
- Field offsets are zero-based and count from the start of the characteristic value or frame.
- `u8`, `u16` and `u32` are unsigned integers of that width. `f32` and `f64` are IEEE 754 floats.

## When a page is wrong

This book describes what Nadi does. If the app's behaviour and a page disagree, the page is out of date: correct it in the same change that altered the behaviour.
