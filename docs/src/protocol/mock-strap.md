# Mock strap

A mock strap is a strap that exists only in software. It produces the same raw characteristic values a real strap sends over Bluetooth, so decoding, smoothing, HRV and the screen all run unchanged. It is for building and testing without a strap or a phone.

There are two kinds: a simulated heart, and a replay of a [raw capture](capture.md).

## What it produces

A sequence of packets, each with three fields.

| Field | Meaning |
|---|---|
| Time | Seconds after the strap connected |
| Characteristic | `2A37` for a [Heart Rate Measurement](heart-rate-measurement.md), `2A19` for battery level |
| Value | The bytes, exactly as a strap would send them |

A simulated strap sends one battery value at time zero, then a heart-rate packet every 0.96 s on average, with up to 0.05 s of jitter either way. That matches the gap measured on a WHOOP 4.0. A simulation never ends. A replay ends with its capture.

## Scenarios

| Name | Wearer | R-R intervals |
|---|---|---|
| `rest` | Seated, about 62 bpm, drifting by 3 bpm over 90 s | Every beat, accurate |
| `workout` | A ten-minute cycle: climb from 70 to 155 bpm over 3 min, hold 3 min, recover over 4 min | Every beat, accurate |
| `whoop4` | The same heart as `rest` | Degraded the way a WHOOP 4.0 degrades them |

`rest` and `workout` describe an ideal strap. They show what the formulas give on clean input. `whoop4` shows what they give on the input the real strap sends on its standard service.

## The simulated heart

Each beat's R-R interval is the sum of three parts.

\\[ \text{rr} = \frac{60000}{h(t)} + A \left( \frac{b}{1000} \right)^2 \sin\!\left( \frac{2\pi t}{4} \right) + 6 \cdot \frac{b}{1000} \cdot n \\]

- \\( h(t) \\) is the scenario's heart rate in bpm at time \\( t \\) seconds, and \\( b = 60000 / h(t) \\) is the matching interval in milliseconds.
- The second term is breathing: one breath every 4 s swings the interval by \\( A = 45 \\) ms for a heart beating once a second, and less for a faster heart. This is [respiratory sinus arrhythmia](https://en.wikipedia.org/wiki/Respiratory_sinus_arrhythmia).
- The third term is noise: \\( n \\) is roughly normal with unit variance.

The heart rate in each packet is the mean over the last four beats. An interval is sent in the first packet after its beat.

Run through Nadi's HRV, `rest` gives an RMSSD near 42 ms and keeps every beat. `workout` gives about 4 ms at its peak.

## How `whoop4` degrades the intervals

These rates are modelled on [what the real strap sent](heart-rate-measurement.md) in captures on 2026-12-26. They rest on under three minutes of data and are a working model, not a measurement of the strap.

| Behaviour | Rule |
|---|---|
| Warm-up | No intervals for the first 30 s |
| Missing beat | 20% of intervals are not sent |
| Floor value | 12% are replaced by raw `0x0145` (317.4 ms) |
| Ceiling value | 3% are replaced by raw `0x0927` (2288.1 ms) |
| Distorted | 20% are scaled by a random factor between 0.65 and 1.35 |
| Accurate | The remaining 45% |

The reported heart rate stays accurate. Run through Nadi's HRV, this scenario gives an RMSSD near 170 ms with about a third of beats filtered out, which is what the real strap produced at rest.

## Repeatability

A simulation is driven by a seed. The same scenario and seed always produce the same packets, on every machine, so a test can assert on exact results.

## Using it

Print what the live screen would show, with no app at all:

```sh
just feed rest 120
just feed whoop4 300
just feed captures/<file>.log
```

Each line is one packet: its time, the smoothed heart rate, RMSSD, SDNN, beats kept out of beats seen, and the packet bytes.

Run the app in the iOS Simulator on a mock strap:

```sh
just sim rest
just sim workout
just sim captures/<file>.log
```

The app also takes launch arguments directly, in the Simulator or on a phone.

| Argument | Effect |
|---|---|
| `-NadiMockFeed rest` | Simulate a strap. Also accepts `workout` and `whoop4`. The Simulator uses `rest` when no argument is given, since it has no Bluetooth. |
| `-NadiMockCapture <path>` | Replay a capture file instead |
| `-NadiMockPrefill <seconds>` | Deliver this much history at once before going live. Default 300. |

With a mock strap the app opens straight on the live screen, with five minutes of history already on the chart, and then continues at real speed. Forgetting the strap returns to the scan screen; Scan starts the mock again. Mock packets are counted but not written to a capture file.

## Limits

- Only the standard heart-rate and battery characteristics are simulated. The WHOOP custom channel is not.
- The simulated heart has no ectopic beats, no movement artefacts and no off-wrist periods.
- A replay delivers packets at their recorded times, including any gaps in the capture.
