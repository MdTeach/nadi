use std::{
    collections::VecDeque,
    sync::{Mutex, PoisonError},
};

use crate::{
    heart_rate::HeartRateMeasurement,
    hrv::{DEFAULT_MIN_BEATS, HrvResult, analyze_hrv},
    smoother::HrSmoother,
};

/// About five minutes of beats at a resting heart rate.
const RR_BUFFER_LEN: usize = 300;

/// What the live screen shows after the latest heart-rate notification.
#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct LiveSnapshot {
    pub bpm: Option<u16>,
    pub hrv: Option<HrvResult>,
}

#[derive(Debug, Default)]
struct LiveState {
    smoother: HrSmoother,
    rr_ms: VecDeque<f64>,
}

/// Turns the raw heart-rate notifications of one connection into display-ready readings.
#[derive(Debug, Default, uniffi::Object)]
pub struct LiveSession {
    state: Mutex<LiveState>,
}

#[uniffi::export]
impl LiveSession {
    #[uniffi::constructor]
    pub fn new() -> Self {
        Self::default()
    }

    /// Returns `None` when `data` is not a valid Heart Rate Measurement.
    pub fn ingest(&self, data: Vec<u8>, at_secs: f64) -> Option<LiveSnapshot> {
        let measurement = HeartRateMeasurement::parse(&data)?;
        let mut state = self.state.lock().unwrap_or_else(PoisonError::into_inner);

        let bpm = state.smoother.add(measurement.bpm, at_secs);
        state.rr_ms.extend(measurement.rr_intervals_ms);
        let excess = state.rr_ms.len().saturating_sub(RR_BUFFER_LEN);
        state.rr_ms.drain(..excess);
        let hrv = analyze_hrv(state.rr_ms.make_contiguous(), DEFAULT_MIN_BEATS);

        Some(LiveSnapshot { bpm, hrv })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const HR_72_WITH_1000MS_RR: [u8; 4] = [0x10, 72, 0x00, 0x04];

    #[test]
    fn reports_heart_rate_before_hrv_is_ready() {
        let session = LiveSession::new();
        let snapshot = session.ingest(HR_72_WITH_1000MS_RR.to_vec(), 0.0).unwrap();
        assert_eq!(snapshot.bpm, Some(72));
        assert_eq!(snapshot.hrv, None);
    }

    #[test]
    fn reports_hrv_once_enough_beats_arrive() {
        let session = LiveSession::new();
        let last = (0..DEFAULT_MIN_BEATS)
            .map(|second| session.ingest(HR_72_WITH_1000MS_RR.to_vec(), second as f64))
            .last()
            .flatten()
            .unwrap();
        let hrv = last.hrv.unwrap();
        assert_eq!(hrv.beats_used, DEFAULT_MIN_BEATS as u32);
        assert_eq!(hrv.rmssd, 0.0);
    }

    #[test]
    fn keeps_only_the_most_recent_beats() {
        let session = LiveSession::new();
        let last = (0..RR_BUFFER_LEN + 50)
            .map(|second| session.ingest(HR_72_WITH_1000MS_RR.to_vec(), second as f64))
            .last()
            .flatten()
            .unwrap();
        assert_eq!(last.hrv.unwrap().beats_seen, RR_BUFFER_LEN as u32);
    }

    #[test]
    fn rejects_invalid_packets() {
        assert_eq!(LiveSession::new().ingest(Vec::new(), 0.0), None);
    }
}
