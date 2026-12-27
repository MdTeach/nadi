# Heart rate zones

A zone says how hard the heart is working, as a share of its maximum. Nadi splits every activity into the time spent in each zone.

## Maximum heart rate

Zones need a maximum heart rate \\( H\_{max} \\). If the profile holds a measured value, that is used. Otherwise it is estimated from age \\( a \\) in years ([Tanaka et al., 2001](https://doi.org/10.1016/S0735-1097(00)01054-8)):

\\[ H\_{max} = 208 - 0.7\,a \\]

rounded to the nearest whole bpm. For a 28-year-old this gives 188 bpm. The estimate has a standard deviation of about 10 bpm between people, so a measured value is better when one is known.

## Zone of a reading

Let \\( f = h / H\_{max} \\) for a heart rate \\( h \\). The zone is the number of floors that \\( f \\) reaches:

| Zone | Range of \\( f \\) | Colour |
|---|---|---|
| Rest (0) | below 0.5 | `#737B84` |
| 1 | 0.5 to 0.6 | `#B5C9D8` |
| 2 | 0.6 to 0.7 | `#3F9BD0` |
| 3 | 0.7 to 0.8 | `#46B894` |
| 4 | 0.8 to 0.9 | `#F8A65A` |
| 5 | 0.9 and above | `#F7631B` |

A reading exactly on a boundary belongs to the higher zone. A reading above \\( H\_{max} \\) is zone 5. If \\( H\_{max} \\) is unknown (zero), every reading counts as rest.

This is the plain percent-of-maximum model. It is not WHOOP's: WHOOP uses heart rate reserve, which also needs a resting heart rate. Nadi does not measure resting heart rate yet, so it does not use that model.

## Time in zone

An activity is a list of samples \\( (t\_i, h\_i) \\), in order, where \\( t\_i \\) is recorded time in seconds since the start (paused time is left out). Sample \\( i \\) accounts for the time until the next sample, capped:

\\[ d\_i = \min(\max(t\_{i+1} - t\_i,\ 0),\ 5) \\]

The last sample accounts for 1 s. The time in zone \\( z \\) is the sum of \\( d\_i \\) over the samples whose zone is \\( z \\).

The 5 s cap means a gap in the data (the strap out of range, for example) is not counted as time in any zone. The zone times can therefore add up to less than the activity's duration.

## Average, peak, lowest

Over the samples of the activity: the mean rounded to the nearest bpm, the maximum, and the minimum. The mean is over samples, not weighted by \\( d\_i \\).

## What is stored

Each sample is the [smoothed heart rate](heart-rate.md), one per strap notification (about one per second). An activity is stored as one JSON file in the app's Application Support folder, under `activities`. The raw packets of the same period are in the [capture file](../protocol/capture.md) of that connection.

## Implementation

`crates/nadi/src/zones.rs`: `estimate_max_heart_rate`, `heart_rate_zone`, `summarize_activity`.
