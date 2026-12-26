# Conventions

## Sources

Where a fact comes from a standard or from another project, the sentence links to it. Where Nadi observed something itself, the page gives the date and how much data it rests on. Open questions are listed as questions.

## Units and notation

| Quantity | Unit | Notes |
|---|---|---|
| Heart rate | beats per minute (bpm) | |
| R-R interval | milliseconds (ms) | Time between two successive heartbeats. After cleaning it is called an NN interval. |
| Timestamps | seconds since the [Unix epoch](https://en.wikipedia.org/wiki/Unix_time), as `f64` | Phone clock at arrival, unless a page says otherwise. |
| Byte order | [little-endian](https://en.wikipedia.org/wiki/Endianness) | Unless a page says otherwise. |

- Bytes are written in [hex](https://en.wikipedia.org/wiki/Hexadecimal) with a `0x` prefix. Bit 0 is the least significant bit.
- Field offsets are zero-based and count from the start of the characteristic value or frame.
- `u8`, `u16` and `u32` are unsigned integers of that width. `f32` and `f64` are [IEEE 754](https://en.wikipedia.org/wiki/IEEE_754) floats.

## When a page is wrong

This book describes what Nadi does. If the app's behaviour and a page disagree, the page is out of date: correct it in the same change that altered the behaviour.
