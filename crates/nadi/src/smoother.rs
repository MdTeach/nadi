use std::{collections::VecDeque, ops::RangeInclusive};

const PLAUSIBLE_BPM: RangeInclusive<u16> = 30..=220;
const WINDOW_SECS: f64 = 10.0;
const MAX_SAMPLES: usize = 40;

/// Reports the median heart rate over a short sliding window, so one odd beat does not move
/// the display.
#[derive(Debug, Default)]
pub struct HrSmoother {
    samples: VecDeque<(f64, u16)>,
}

impl HrSmoother {
    pub fn add(&mut self, bpm: u16, at_secs: f64) -> Option<u16> {
        if PLAUSIBLE_BPM.contains(&bpm) {
            self.samples.push_back((at_secs, bpm));
        }
        self.samples
            .retain(|&(sampled_at, _)| at_secs - sampled_at <= WINDOW_SECS);
        while self.samples.len() > MAX_SAMPLES {
            self.samples.pop_front();
        }

        let mut sorted: Vec<u16> = self.samples.iter().map(|&(_, bpm)| bpm).collect();
        sorted.sort_unstable();
        sorted.get(sorted.len() / 2).copied()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const START: f64 = 1_000.0;

    #[test]
    fn reports_median_so_one_spike_is_ignored() {
        let mut smoother = HrSmoother::default();
        smoother.add(60, START);
        smoother.add(200, START + 1.0);
        assert_eq!(smoother.add(62, START + 2.0), Some(62));
    }

    #[test]
    fn ignores_implausible_values() {
        let mut smoother = HrSmoother::default();
        assert_eq!(smoother.add(0, START), None);
        smoother.add(70, START + 1.0);
        assert_eq!(smoother.add(255, START + 2.0), Some(70));
    }

    #[test]
    fn forgets_samples_older_than_the_window() {
        let mut smoother = HrSmoother::default();
        smoother.add(50, START);
        assert_eq!(smoother.add(90, START + WINDOW_SECS + 1.0), Some(90));
    }
}
