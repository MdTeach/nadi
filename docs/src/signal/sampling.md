# Sampling

[Sampling](https://en.wikipedia.org/wiki/Sampling_(signal_processing)) is measuring a continuous quantity at discrete moments. Three different rates matter between your wrist and the screen, and confusing them leads to wrong formulas.

## Three rates

| Rate | What it is | Value on the WHOOP 4.0 |
|---|---|---|
| Sensor rate | How often the strap reads its [optical sensor](https://en.wikipedia.org/wiki/Photoplethysmography) and accelerometer | About 437 Hz optical and 100 Hz motion, according to [NOOP's notes](https://github.com/muftiarfan/noop/blob/main/docs/BLE_REVERSE_ENGINEERING.md) |
| Beat rate | One event per heartbeat, detected by the strap from the optical signal | Your heart rate: about 1 Hz at 60 bpm |
| Report rate | How often the strap sends a heart-rate notification | Mean gap 0.96 s, longest 1.05 s, measured over 23 packets on 2026-12-26 |

Nadi does not see the sensor-rate signal on the standard heart-rate service. The strap does the beat detection itself and sends the result.

## What arrives

Each notification carries two different kinds of data. See [Heart Rate Measurement packet](../protocol/heart-rate-measurement.md) for the bytes.

- **Heart rate** is a regularly reported value: one number per notification.
- **[R-R intervals](https://en.wikipedia.org/wiki/RR_interval)** are event data: one value per heartbeat since the previous notification. A notification can carry zero, one or several.

So the R-R series is not uniformly sampled in time. It is indexed by beat. At 45 bpm some notifications carry no interval; at 150 bpm most carry two or three.

## Resolution

R-R intervals are sent in units of 1/1024 s, as the [Heart Rate Service specification](https://www.bluetooth.com/specifications/specs/heart-rate-service/) defines. The smallest step is therefore

\\[ \frac{1000}{1024}\ \text{ms} \approx 0.977\ \text{ms}. \\]

This [quantisation](https://en.wikipedia.org/wiki/Quantization_(signal_processing)) is small next to typical RMSSD values (tens of milliseconds), but it is a floor on how fine a difference between two beats can be resolved.

## Timestamps

The standard packet carries no timestamp. Nadi stamps each notification with the phone's clock when it arrives.

- Arrival time includes Bluetooth delivery delay, which varies from packet to packet ([jitter](https://en.wikipedia.org/wiki/Jitter)).
- This affects only *when* a heart-rate value is plotted and which values fall inside the smoothing window.
- It does not affect HRV. R-R intervals are durations measured on the strap, so their values do not depend on when the packet arrived.

## Consequences for formulas

- Heart-rate smoothing works on a time window, using arrival timestamps. See [Heart rate](../metrics/heart-rate.md).
- HRV works on a count of beats, not a span of time. See [Heart rate variability](../metrics/hrv.md).
- A lost notification loses its R-R intervals. The next interval then appears to follow the last one received, which creates a false successive difference. Nadi does not detect this yet.

## Open questions

- Does the WHOOP 4.0 include R-R intervals in every notification on the standard service? No: 11 of 23 packets, and fewer intervals than beats. See [the packet page](../protocol/heart-rate-measurement.md#r-r-intervals-are-incomplete-and-noisy).
- Is the R-R series complete at rest? No: about 80% of beats after a 30 s warm-up, and half of those disagree with the reported heart rate.
- Can notification loss be detected on the standard service at all? Not known.
