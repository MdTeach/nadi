/// Lower bounds of zones 1 to 5, as fractions of maximum heart rate.
const ZONE_FLOORS: [f64; 5] = [0.5, 0.6, 0.7, 0.8, 0.9];
const ZONE_COUNT: usize = ZONE_FLOORS.len() + 1;
/// Longest stretch one sample accounts for, so a dropout or pause is not counted as time in a zone.
const MAX_SAMPLE_SPAN_SECS: f64 = 5.0;

/// One smoothed heart-rate reading, timed from the start of an activity.
#[derive(Debug, Clone, Copy, PartialEq, uniffi::Record)]
pub struct HrSample {
    pub at_secs: f64,
    pub bpm: u16,
}

/// Heart-rate figures for one activity. `zone_secs` holds zone 0 (rest) to zone 5.
#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct ActivitySummary {
    pub average_bpm: Option<u16>,
    pub peak_bpm: Option<u16>,
    pub lowest_bpm: Option<u16>,
    pub zone_secs: Vec<f64>,
}

/// Estimates maximum heart rate from age (Tanaka et al. 2001: 208 − 0.7 × age).
#[uniffi::export]
pub fn estimate_max_heart_rate(age_years: u32) -> u16 {
    (208.0 - 0.7 * f64::from(age_years)).round().max(0.0) as u16
}

/// Returns the zone, 0 (rest) to 5, that `bpm` falls in for a given maximum heart rate.
#[uniffi::export]
pub fn heart_rate_zone(bpm: u16, max_bpm: u16) -> u8 {
    if max_bpm == 0 {
        return 0;
    }
    let fraction = f64::from(bpm) / f64::from(max_bpm);
    ZONE_FLOORS
        .iter()
        .filter(|&&floor| fraction >= floor)
        .count() as u8
}

/// Summarises an activity's samples, which must be in time order.
#[uniffi::export]
pub fn summarize_activity(samples: Vec<HrSample>, max_bpm: u16) -> ActivitySummary {
    let mut zone_secs = vec![0.0; ZONE_COUNT];
    for (index, sample) in samples.iter().enumerate() {
        let span = samples
            .get(index + 1)
            .map_or(1.0, |next| next.at_secs - sample.at_secs)
            .clamp(0.0, MAX_SAMPLE_SPAN_SECS);
        zone_secs[usize::from(heart_rate_zone(sample.bpm, max_bpm))] += span;
    }

    let total: u64 = samples.iter().map(|sample| u64::from(sample.bpm)).sum();
    let average_bpm =
        (!samples.is_empty()).then(|| (total as f64 / samples.len() as f64).round() as u16);

    ActivitySummary {
        average_bpm,
        peak_bpm: samples.iter().map(|sample| sample.bpm).max(),
        lowest_bpm: samples.iter().map(|sample| sample.bpm).min(),
        zone_secs,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const MAX_BPM: u16 = 200;

    fn samples(readings: &[(f64, u16)]) -> Vec<HrSample> {
        readings
            .iter()
            .map(|&(at_secs, bpm)| HrSample { at_secs, bpm })
            .collect()
    }

    #[test]
    fn estimates_max_heart_rate_from_age() {
        assert_eq!(estimate_max_heart_rate(28), 188);
        assert_eq!(estimate_max_heart_rate(40), 180);
    }

    #[test]
    fn zone_boundaries_belong_to_the_higher_zone() {
        assert_eq!(heart_rate_zone(99, MAX_BPM), 0);
        assert_eq!(heart_rate_zone(100, MAX_BPM), 1);
        assert_eq!(heart_rate_zone(139, MAX_BPM), 2);
        assert_eq!(heart_rate_zone(140, MAX_BPM), 3);
        assert_eq!(heart_rate_zone(180, MAX_BPM), 5);
        assert_eq!(heart_rate_zone(230, MAX_BPM), 5);
    }

    #[test]
    fn unknown_max_heart_rate_counts_as_rest() {
        assert_eq!(heart_rate_zone(150, 0), 0);
    }

    #[test]
    fn splits_time_between_zones() {
        let summary = summarize_activity(
            samples(&[(0.0, 90), (1.0, 90), (2.0, 150), (3.0, 150)]),
            MAX_BPM,
        );
        assert_eq!(summary.zone_secs, vec![2.0, 0.0, 0.0, 2.0, 0.0, 0.0]);
        assert_eq!(summary.average_bpm, Some(120));
        assert_eq!(summary.peak_bpm, Some(150));
        assert_eq!(summary.lowest_bpm, Some(90));
    }

    #[test]
    fn caps_the_time_a_sample_covers_across_a_gap() {
        let summary = summarize_activity(samples(&[(0.0, 90), (60.0, 90)]), MAX_BPM);
        assert_eq!(summary.zone_secs[0], MAX_SAMPLE_SPAN_SECS + 1.0);
    }

    #[test]
    fn empty_activity_has_no_readings() {
        let summary = summarize_activity(Vec::new(), MAX_BPM);
        assert_eq!(summary.average_bpm, None);
        assert_eq!(summary.zone_secs, vec![0.0; ZONE_COUNT]);
    }
}
