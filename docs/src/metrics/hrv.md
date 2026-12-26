# Heart rate variability

[Heart rate variability](https://en.wikipedia.org/wiki/Heart_rate_variability) (HRV) describes how much the time between heartbeats changes from one beat to the next. Nadi computes the standard time-domain measures from R-R intervals.

## Input

A sequence of R-R intervals in milliseconds, in the order the beats occurred. After cleaning, the intervals are called NN intervals ("normal to normal"), written \\( x\_1, x\_2, \dots, x\_N \\).

## Cleaning

[Optical sensors](https://en.wikipedia.org/wiki/Photoplethysmography) mis-detect beats. One missed or extra beat produces a very long or very short interval, and because RMSSD squares differences, a single bad interval can dominate the result. Cleaning runs in two passes.

**1. Range filter.** Drop any interval outside 300 to 2000 ms. These bounds correspond to 200 bpm and 30 bpm.

**2. [Ectopic](https://en.wikipedia.org/wiki/Ectopic_beat) filter.** For each remaining interval \\( x\_i \\), take the window of five intervals centred on it and let \\( m\_i \\) be the median of that window. Drop \\( x\_i \\) if

\\[ \frac{|x\_i - m\_i|}{m\_i} > 0.20. \\]

The first two and last two intervals have no full window and are kept.

The median is taken over the range-filtered sequence, and all decisions are made against that sequence. Dropping one interval does not change the window used to judge its neighbours.

## Formulas

All three follow the [1996 Task Force definitions](https://doi.org/10.1161/01.CIR.93.5.1043).

Mean NN interval:

\\[ \bar{x} = \frac{1}{N} \sum\_{i=1}^{N} x\_i \\]

RMSSD, the [root mean square](https://en.wikipedia.org/wiki/Root_mean_square) of successive differences:

\\[ \text{RMSSD} = \sqrt{ \frac{1}{N-1} \sum\_{i=1}^{N-1} \left( x\_{i+1} - x\_i \right)^2 } \\]

SDNN, the sample [standard deviation](https://en.wikipedia.org/wiki/Standard_deviation) of NN intervals:

\\[ \text{SDNN} = \sqrt{ \frac{1}{N-1} \sum\_{i=1}^{N} \left( x\_i - \bar{x} \right)^2 } \\]

RMSSD reflects fast, beat-to-beat change and is the figure most wearables report as "HRV". SDNN reflects all variation in the window, including slow drift.

A result is produced only when \\( N \ge 20 \\).

## Worked example

For \\( x = (800, 810, 790, 800) \\) ms, with the minimum lowered to 4 for the test:

- Successive differences: \\( 10, -20, 10 \\). Squares sum to 600.
- \\( \text{RMSSD} = \sqrt{600 / 3} = \sqrt{200} \approx 14.14 \\) ms.
- \\( \bar{x} = 800 \\). Squared deviations sum to 200.
- \\( \text{SDNN} = \sqrt{200 / 3} \approx 8.16 \\) ms.

## Live window

The live screen computes HRV over the most recent 300 raw intervals, recomputed on every packet. This is a count of beats, not a span of time: about 5 minutes at 60 bpm and about 2.5 minutes at 120 bpm.

The result also reports how many intervals were seen and how many survived cleaning, so a reading built on heavily filtered data is visible as such.

## Constants

| Constant | Value | Reason |
|---|---|---|
| Plausible R-R range | 300 to 2000 ms | 30 to 200 bpm; common in HRV tooling |
| Ectopic threshold | 20% | The classical rule attributed to Malik et al. |
| Ectopic window | 5 intervals | Smallest odd window that tolerates one bad neighbour |
| Minimum NN count | 20 | Below this the estimate is too noisy to show |
| Live buffer | 300 intervals | Roughly the 5-minute short-term recording at rest |

The range, threshold, window and minimum match [NOOP's analyser](https://github.com/muftiarfan/noop/blob/main/docs/ANALYTICS.md), which is where the starting values came from.

## Known inaccuracies

- **The input may not be a beat series.** The first capture showed fewer intervals than beats and values far from the reported heart rate. See [the packet page](../protocol/heart-rate-measurement.md#r-r-intervals-are-incomplete-and-noisy). A capture at rest was no better: of 61 intervals, cleaning kept 35, and those gave an RMSSD of 170 ms and SDNN of 173 ms, far above what a seated adult at 80 bpm plausibly produces. Treat the live HRV figure as wrong on this service.
- **The range filter passes the strap's floor value.** The strap repeatedly sends 317.4 ms, which looks like a clamp and sits just inside the 300 ms lower bound. Only the ectopic filter can catch it.
- **Differences across removed beats.** When an interval is dropped, the intervals on either side become neighbours and their difference enters RMSSD, although those beats were not consecutive. Research tools either interpolate the removed beat or skip that difference. Nadi does neither yet.
- **Lost packets.** A dropped notification removes intervals silently, with the same effect.
- **Window is not time-based.** The [Task Force](https://doi.org/10.1161/01.CIR.93.5.1043) short-term standard is a 5-minute recording. A 300-beat buffer covers less time at higher heart rates, so live values at rest and during exercise are not comparable.
- **Posture and movement.** HRV is meaningful at rest. The live value is computed regardless of what you are doing.
- **No [frequency-domain](https://en.wikipedia.org/wiki/Spectral_density) measures.** LF, HF and their ratio are not computed.

## Open questions

- Should the live window be defined in seconds instead of beats?
- Should successive differences that span a removed beat be excluded?
- For comparison with another device's nightly HRV, which window should Nadi use: the whole night, the last deep-sleep period, or fixed 5-minute segments?
