use std::ops::RangeInclusive;

const PLAUSIBLE_RR_MS: RangeInclusive<f64> = 300.0..=2000.0;
const ECTOPIC_THRESHOLD: f64 = 0.20;
const ECTOPIC_WINDOW_RADIUS: usize = 2;
const ECTOPIC_WINDOW_LEN: usize = 2 * ECTOPIC_WINDOW_RADIUS + 1;
pub(crate) const DEFAULT_MIN_BEATS: usize = 20;

/// Time-domain heart rate variability (Task Force 1996 definitions), in milliseconds.
#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct HrvResult {
    pub rmssd: f64,
    pub sdnn: f64,
    pub mean_nn: f64,
    pub beats_used: u32,
    pub beats_seen: u32,
}

/// Drops out-of-range intervals, then any beat more than 20% away from the median of its
/// neighbours.
pub fn clean_rr(rr_ms: &[f64]) -> Vec<f64> {
    let in_range: Vec<f64> = rr_ms
        .iter()
        .copied()
        .filter(|rr| PLAUSIBLE_RR_MS.contains(rr))
        .collect();

    in_range
        .iter()
        .enumerate()
        .filter(|&(i, &rr)| {
            let lower = i.saturating_sub(ECTOPIC_WINDOW_RADIUS);
            let upper = (i + ECTOPIC_WINDOW_RADIUS).min(in_range.len() - 1);
            let mut neighbours = in_range[lower..=upper].to_vec();
            if neighbours.len() < ECTOPIC_WINDOW_LEN {
                return true;
            }
            neighbours.sort_by(f64::total_cmp);
            let median = neighbours[neighbours.len() / 2];
            (rr - median).abs() / median <= ECTOPIC_THRESHOLD
        })
        .map(|(_, &rr)| rr)
        .collect()
}

pub fn analyze_hrv(rr_ms: &[f64], min_beats: usize) -> Option<HrvResult> {
    let nn = clean_rr(rr_ms);
    if nn.len() < min_beats.max(2) {
        return None;
    }

    let count = nn.len() as f64;
    let mean_nn = nn.iter().sum::<f64>() / count;
    let successive_sq: f64 = nn.windows(2).map(|pair| (pair[1] - pair[0]).powi(2)).sum();
    let deviation_sq: f64 = nn.iter().map(|rr| (rr - mean_nn).powi(2)).sum();

    Some(HrvResult {
        rmssd: (successive_sq / (count - 1.0)).sqrt(),
        sdnn: (deviation_sq / (count - 1.0)).sqrt(),
        mean_nn,
        beats_used: u32::try_from(nn.len()).ok()?,
        beats_seen: u32::try_from(rr_ms.len()).ok()?,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    const EPSILON: f64 = 1e-9;

    #[test]
    fn computes_rmssd_and_sdnn() {
        let result = analyze_hrv(&[800.0, 810.0, 790.0, 800.0], 4).unwrap();
        assert!((result.rmssd - 200.0_f64.sqrt()).abs() < EPSILON);
        assert!((result.sdnn - (200.0_f64 / 3.0).sqrt()).abs() < EPSILON);
        assert_eq!(result.mean_nn, 800.0);
    }

    #[test]
    fn drops_out_of_range_and_ectopic_beats() {
        let mut rr = vec![800.0; 25];
        rr[10] = 1200.0;
        rr[15] = 2500.0;
        rr[20] = 100.0;
        assert_eq!(clean_rr(&rr), vec![800.0; 22]);
    }

    #[test]
    fn returns_none_with_too_few_beats() {
        assert_eq!(analyze_hrv(&[800.0; 19], DEFAULT_MIN_BEATS), None);
    }

    #[test]
    fn reports_beats_seen_and_used() {
        let mut rr = vec![800.0; 30];
        rr[12] = 5000.0;
        let result = analyze_hrv(&rr, DEFAULT_MIN_BEATS).unwrap();
        assert_eq!(result.beats_seen, 30);
        assert_eq!(result.beats_used, 29);
    }
}
