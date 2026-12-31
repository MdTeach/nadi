# Heart rate

The number on the live screen is a smoothed heart rate, not the raw value from each packet.

## Why smooth

The strap's reported heart rate moves from beat to beat. That movement is real (it is what HRV measures), but a number that flickers every second is hard to read. A single mis-detected beat can also produce a spike.

## Method

Keep the plausible samples from a short trailing window and report their median, a small [median filter](https://en.wikipedia.org/wiki/Median_filter).

Let \\( S \\) be the set of samples \\( (t\_i, h\_i) \\) received so far, where \\( t\_i \\) is the arrival time in seconds and \\( h\_i \\) the heart rate in bpm. At time \\( t \\):

\\[ W(t) = \\{\, h\_i : t - t\_i \le 10,\ 30 \le h\_i \le 220 \,\\} \\]

Keep at most the 40 most recent members of \\( W(t) \\), sort them, and report the element at index \\( \lfloor n/2 \rfloor \\), where \\( n \\) is the count. For odd \\( n \\) this is the median. For even \\( n \\) it is the upper of the two middle values, which keeps the result an integer that was actually observed.

If \\( W(t) \\) is empty, nothing is reported.

## Constants

| Constant | Value | Reason |
|---|---|---|
| Window | 10 s | Long enough to hide beat-to-beat movement, short enough to follow a change in effort within a few seconds |
| Maximum samples | 40 | Bounds memory if packets arrive faster than expected |
| Plausible range | 30 to 220 bpm | Rejects zero and sensor garbage |

The same window and range are used by [NOOP's live display](https://github.com/muftiarfan/noop/blob/main/docs/ANALYTICS.md), which is where the starting values came from.

## Why median, not mean

One spike of 200 bpm among nine samples near 60 moves the mean to 74 and leaves the median at 60. The median rejects isolated outliers without adding lag.

## Properties

- **Lag.** After a step change in heart rate, the reported value follows once more than half the window holds new samples: about 5 s at one sample per second.
- **Timestamps.** The window uses arrival time, so delivery jitter can move a sample in or out of the window by a fraction of a second. See [Sampling](../signal/sampling.md).
- **Not stored.** The smoothed value is for display. Any stored record should keep the raw value.
- **Reads high in motion.** The strap's own value can be far above the true heart rate while the arm moves. See below.

## Accuracy in motion

Each packet can carry both a heart rate and the [R-R intervals](../protocol/heart-rate-measurement.md) between beats, so one can be checked against the other. Over captures from one WHOOP 4.0 between 26 and 29 December 2026, every run of at least six intervals that each differed by less than 10% from the one before was compared with the heart rate reported alongside it:

| Reported heart rate | Runs | Agree within 10 bpm | Median excess over the intervals |
|---|---|---|---|
| 50 to 59 bpm | 975 | 97% | -3 bpm |
| 60 to 69 bpm | 1448 | 97% | -3 bpm |
| 70 to 79 bpm | 611 | 93% | -3 bpm |
| 80 to 89 bpm | 128 | 91% | -4 bpm |
| 90 to 99 bpm | 20 | 75% | +4 bpm |
| 100 to 109 bpm | 5 | 0% | +20 bpm |
| 140 to 149 bpm | 3 | 0% | +53 bpm |

Above 100 bpm there are only eight runs, because the strap sends few usable intervals in motion, so the size of the error is uncertain. The smoothing does not cause it: the raw packets already hold the high value.

## Open questions

- Should samples flagged as poor sensor contact be excluded?
- Is 10 s right during exercise, where a faster response may be wanted?
