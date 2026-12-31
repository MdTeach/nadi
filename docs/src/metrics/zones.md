# Heart rate zones

A zone says how hard the heart is working, as a share of the range between its resting and maximum rates. Nadi splits every activity into the time spent in each zone.

## Maximum heart rate

Zones need a maximum heart rate \\( H\_{max} \\). If the profile holds a measured value, that is used. Otherwise it is estimated from age \\( a \\) in years ([Tanaka et al., 2001](https://doi.org/10.1016/S0735-1097(00)01054-8)):

\\[ H\_{max} = 208 - 0.7\,a \\]

rounded to the nearest whole bpm. For a 28-year-old this gives 188 bpm. The estimate has a standard deviation of about 10 bpm between people, so a measured value is better when one is known.

## Resting heart rate

The profile can hold a known resting heart rate \\( H\_{rest} \\). Otherwise Nadi measures it: for each day, the lowest five-minute average of the [smoothed heart rate](heart-rate.md), checked every 30 s. A window counts only if it holds at least 240 readings, and a day only if it has at least 3 h of such windows. \\( H\_{rest} \\) is the median of the daily lows over the last 14 days.

On one strap, 27 to 29 December 2026 gave lows of 54.1, 54.1 and 57.4 bpm over 8 to 13 h a day.

## Zone of a reading

For a heart rate \\( h \\), let \\( f \\) be its share of the heart rate reserve ([Karvonen et al., 1957](https://pubmed.ncbi.nlm.nih.gov/13470504/)):

\\[ f = \frac{h - H\_{rest}}{H\_{max} - H\_{rest}} \\]

The zone is the number of floors that \\( f \\) reaches:

| Zone | Range of \\( f \\) | Colour |
|---|---|---|
| Rest (0) | below 0.5 | `#737B84` |
| 1 | 0.5 to 0.6 | `#B5C9D8` |
| 2 | 0.6 to 0.7 | `#3F9BD0` |
| 3 | 0.7 to 0.8 | `#46B894` |
| 4 | 0.8 to 0.9 | `#F8A65A` |
| 5 | 0.9 and above | `#F7631B` |

A reading exactly on a boundary belongs to the higher zone. A reading above \\( H\_{max} \\) is zone 5. If \\( H\_{max} \\) is unknown (zero), every reading counts as rest.

WHOOP [also uses heart rate reserve](https://www.whoop.com/us/en/thelocker/more-personalized-heart-rate-zones-with-whoop/), with its own resting and maximum values, so the same heart rate can still fall in a different zone there.

While no resting heart rate is known, \\( H\_{rest} \\) is taken as 0 and \\( f \\) is the share of maximum heart rate. That puts most readings a zone higher: at a maximum of 190 bpm, 150 bpm is zone 3 by share of maximum, and zone 2 by reserve with a resting rate of 60.

## Time in zone

An activity is a list of samples \\( (t\_i, h\_i) \\), in order, where \\( t\_i \\) is recorded time in seconds since the start (paused time is left out). Sample \\( i \\) accounts for the time until the next sample, capped:

\\[ d\_i = \min(\max(t\_{i+1} - t\_i,\ 0),\ 5) \\]

The last sample accounts for 1 s. The time in zone \\( z \\) is the sum of \\( d\_i \\) over the samples whose zone is \\( z \\).

The 5 s cap means a gap in the data (the strap out of range, for example) is not counted as time in any zone. The zone times can therefore add up to less than the activity's duration. The activity page then says how long there was no heart rate, and how long the activity was paused.

## Average, peak, lowest

Over the samples of the activity: the mean rounded to the nearest bpm, the maximum, and the minimum. The mean is over samples, not weighted by \\( d\_i \\).

## What is stored

Each sample is the [smoothed heart rate](heart-rate.md), one per strap notification (about one per second). An activity is stored as one JSON file in the app's Application Support folder, under `activities`. The raw packets of the same period are in the [capture file](../protocol/capture.md) of that connection.

## Implementation

`crates/nadi/src/zones.rs`: `estimate_max_heart_rate`, `heart_rate_zone`, `summarize_activity`.
