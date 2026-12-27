//! A stand-in strap: produces the packets a strap would send, for development without hardware.
//!
//! A [`MockStrap`] either simulates a heart from a seed or replays a capture file. Both yield the
//! same raw characteristic values the app receives over Bluetooth, so everything downstream runs
//! unchanged.

use std::{
    collections::VecDeque,
    f64::consts::TAU,
    sync::{Mutex, PoisonError},
};

use crate::capture::{CaptureRecord, HEART_RATE_MEASUREMENT_UUID};

pub const BATTERY_LEVEL_UUID: &str = "2A19";

/// Mean gap between notifications measured on a WHOOP 4.0.
const REPORT_INTERVAL_SECS: f64 = 0.96;
const REPORT_JITTER_SECS: f64 = 0.05;
const RR_UNITS_PER_MS: f64 = 1.024;
const BREATH_PERIOD_SECS: f64 = 4.0;
/// Peak swing of the R-R interval with breathing, for a heart beating once a second.
const BREATH_SWING_MS: f64 = 45.0;
const BEAT_NOISE_MS: f64 = 6.0;
/// The heart rate reported is the mean over this many recent beats.
const BPM_AVERAGING_BEATS: usize = 4;
const BATTERY_PERCENT: u8 = 85;
const FLAG_RR_PRESENT: u8 = 0x10;

const REST_BPM: f64 = 62.0;
const WORKOUT_CYCLE_SECS: f64 = 600.0;
const WORKOUT_REST_BPM: f64 = 70.0;
const WORKOUT_PEAK_BPM: f64 = 155.0;

/// How the WHOOP 4.0 degraded R-R intervals on its standard service in our captures.
const WHOOP4_WARM_UP_SECS: f64 = 30.0;
const WHOOP4_DROP_CHANCE: f64 = 0.20;
const WHOOP4_FLOOR_CHANCE: f64 = 0.12;
const WHOOP4_CEILING_CHANCE: f64 = 0.03;
const WHOOP4_DISTORT_CHANCE: f64 = 0.20;
const WHOOP4_DISTORT_FRACTION: f64 = 0.35;
const WHOOP4_FLOOR_RAW: u16 = 0x0145;
const WHOOP4_CEILING_RAW: u16 = 0x0927;

/// What the simulated wearer is doing, and how faithfully the strap reports it.
#[derive(Debug, Clone, Copy, PartialEq, Eq, uniffi::Enum)]
pub enum MockScenario {
    /// Seated at rest. Every beat is reported, accurately.
    Rest,
    /// A ten-minute cycle: warm up, hold a hard effort, recover. Every beat is reported.
    Workout,
    /// At rest, with R-R intervals degraded the way a WHOOP 4.0 degrades them.
    Whoop4Standard,
}

impl MockScenario {
    fn bpm_at(self, secs: f64) -> f64 {
        match self {
            Self::Rest | Self::Whoop4Standard => REST_BPM + 3.0 * (TAU * secs / 90.0).sin(),
            Self::Workout => {
                let phase = (secs % WORKOUT_CYCLE_SECS) / WORKOUT_CYCLE_SECS;
                let effort = match phase {
                    p if p < 0.3 => p / 0.3,
                    p if p < 0.6 => 1.0,
                    p => 1.0 - (p - 0.6) / 0.4,
                };
                WORKOUT_REST_BPM + (WORKOUT_PEAK_BPM - WORKOUT_REST_BPM) * effort
            }
        }
    }
}

/// One characteristic value, due `at_secs` after the strap connected.
#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct MockPacket {
    pub at_secs: f64,
    pub characteristic: String,
    pub data: Vec<u8>,
}

/// SplitMix64: small, seedable, and identical on every platform.
#[derive(Debug)]
struct Rng(u64);

impl Rng {
    fn next_u64(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9E37_79B9_7F4A_7C15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
        z ^ (z >> 31)
    }

    /// Uniform in `[0, 1)`.
    fn unit(&mut self) -> f64 {
        (self.next_u64() >> 11) as f64 / (1u64 << 53) as f64
    }

    /// Uniform in `[-1, 1)`.
    fn signed_unit(&mut self) -> f64 {
        self.unit() * 2.0 - 1.0
    }

    /// Roughly normal with unit variance: the sum of twelve uniforms.
    fn gaussian(&mut self) -> f64 {
        (0..12).map(|_| self.unit()).sum::<f64>() - 6.0
    }
}

#[derive(Debug)]
struct Simulation {
    scenario: MockScenario,
    rng: Rng,
    next_report_secs: f64,
    next_beat_secs: f64,
    next_rr_ms: f64,
    recent_rr_ms: VecDeque<f64>,
    battery_sent: bool,
}

impl Simulation {
    fn new(scenario: MockScenario, seed: u64) -> Self {
        let mut simulation = Self {
            scenario,
            rng: Rng(seed),
            next_report_secs: REPORT_INTERVAL_SECS,
            next_beat_secs: 0.0,
            next_rr_ms: 0.0,
            recent_rr_ms: VecDeque::with_capacity(BPM_AVERAGING_BEATS),
            battery_sent: false,
        };
        simulation.schedule_beat();
        simulation
    }

    fn schedule_beat(&mut self) {
        let at = self.next_beat_secs;
        let base_ms = 60_000.0 / self.scenario.bpm_at(at);
        // Breathing moves a slow heart more than a fast one.
        let swing_ms = BREATH_SWING_MS * (base_ms / 1000.0).powi(2);
        let breath_ms = swing_ms * (TAU * at / BREATH_PERIOD_SECS).sin();
        let noise_ms = BEAT_NOISE_MS * (base_ms / 1000.0) * self.rng.gaussian();
        self.next_rr_ms = base_ms + breath_ms + noise_ms;
        self.next_beat_secs = at + self.next_rr_ms / 1000.0;
    }

    fn next_packet(&mut self) -> MockPacket {
        if !self.battery_sent {
            self.battery_sent = true;
            return MockPacket {
                at_secs: 0.0,
                characteristic: BATTERY_LEVEL_UUID.to_owned(),
                data: vec![BATTERY_PERCENT],
            };
        }

        let at_secs = self.next_report_secs;
        let mut reported_raw = Vec::new();
        while self.next_beat_secs <= at_secs {
            let rr_ms = self.next_rr_ms;
            if self.recent_rr_ms.len() == BPM_AVERAGING_BEATS {
                self.recent_rr_ms.pop_front();
            }
            self.recent_rr_ms.push_back(rr_ms);
            reported_raw.extend(self.report_rr(rr_ms, self.next_beat_secs));
            self.schedule_beat();
        }
        self.next_report_secs += REPORT_INTERVAL_SECS + REPORT_JITTER_SECS * self.rng.signed_unit();

        let bpm = if self.recent_rr_ms.is_empty() {
            self.scenario.bpm_at(at_secs)
        } else {
            60_000.0 * self.recent_rr_ms.len() as f64 / self.recent_rr_ms.iter().sum::<f64>()
        };

        let flags = if reported_raw.is_empty() {
            0
        } else {
            FLAG_RR_PRESENT
        };
        let mut data = vec![flags, bpm.round().clamp(0.0, 255.0) as u8];
        data.extend(reported_raw.iter().flat_map(|raw| raw.to_le_bytes()));

        MockPacket {
            at_secs,
            characteristic: HEART_RATE_MEASUREMENT_UUID.to_owned(),
            data,
        }
    }

    /// The raw R-R value the strap sends for a beat, or `None` when it sends nothing.
    fn report_rr(&mut self, rr_ms: f64, beat_secs: f64) -> Option<u16> {
        let exact = (rr_ms * RR_UNITS_PER_MS).round() as u16;
        if self.scenario != MockScenario::Whoop4Standard {
            return Some(exact);
        }
        if beat_secs < WHOOP4_WARM_UP_SECS {
            return None;
        }

        let roll = self.rng.unit();
        let floor_below = WHOOP4_DROP_CHANCE + WHOOP4_FLOOR_CHANCE;
        let ceiling_below = floor_below + WHOOP4_CEILING_CHANCE;
        let distort_below = ceiling_below + WHOOP4_DISTORT_CHANCE;
        match roll {
            r if r < WHOOP4_DROP_CHANCE => None,
            r if r < floor_below => Some(WHOOP4_FLOOR_RAW),
            r if r < ceiling_below => Some(WHOOP4_CEILING_RAW),
            r if r < distort_below => {
                let factor = 1.0 + WHOOP4_DISTORT_FRACTION * self.rng.signed_unit();
                Some((f64::from(exact) * factor).round() as u16)
            }
            _ => Some(exact),
        }
    }
}

#[derive(Debug)]
enum Source {
    Simulated(Simulation),
    Replay(VecDeque<MockPacket>),
}

/// A strap that exists only in software. Ask it for packets in order.
#[derive(Debug, uniffi::Object)]
pub struct MockStrap {
    source: Mutex<Source>,
}

#[uniffi::export]
impl MockStrap {
    /// A simulated heart. The same scenario and seed always produce the same packets.
    #[uniffi::constructor]
    pub fn simulated(scenario: MockScenario, seed: u64) -> Self {
        Self {
            source: Mutex::new(Source::Simulated(Simulation::new(scenario, seed))),
        }
    }

    /// Replays the text of a capture file, with times counted from its first record.
    #[uniffi::constructor]
    pub fn from_capture(text: String) -> Self {
        let records: Vec<CaptureRecord> =
            text.lines().filter_map(CaptureRecord::parse_line).collect();
        let started_at = records.first().map_or(0.0, |record| record.at_secs);
        let packets = records
            .into_iter()
            .map(|record| MockPacket {
                at_secs: record.at_secs - started_at,
                characteristic: record.characteristic,
                data: record.data,
            })
            .collect();
        Self {
            source: Mutex::new(Source::Replay(packets)),
        }
    }

    /// The next packet in order. A simulation never ends; a replay returns `None` when it does.
    pub fn next_packet(&self) -> Option<MockPacket> {
        match &mut *self.source.lock().unwrap_or_else(PoisonError::into_inner) {
            Source::Simulated(simulation) => Some(simulation.next_packet()),
            Source::Replay(packets) => packets.pop_front(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{heart_rate::HeartRateMeasurement, live::LiveSession};

    const SEED: u64 = 7;

    fn heart_rate_packets(scenario: MockScenario, secs: f64) -> Vec<(f64, HeartRateMeasurement)> {
        let strap = MockStrap::simulated(scenario, SEED);
        std::iter::from_fn(|| strap.next_packet())
            .take_while(|packet| packet.at_secs <= secs)
            .filter(|packet| packet.characteristic == HEART_RATE_MEASUREMENT_UUID)
            .map(|packet| {
                let parsed = HeartRateMeasurement::parse(&packet.data).expect("valid packet");
                (packet.at_secs, parsed)
            })
            .collect()
    }

    #[test]
    fn same_seed_gives_same_packets() {
        let first = MockStrap::simulated(MockScenario::Whoop4Standard, SEED);
        let second = MockStrap::simulated(MockScenario::Whoop4Standard, SEED);
        for _ in 0..500 {
            assert_eq!(first.next_packet(), second.next_packet());
        }
    }

    #[test]
    fn battery_comes_first_then_heart_rate_about_once_a_second() {
        let strap = MockStrap::simulated(MockScenario::Rest, SEED);
        let battery = strap.next_packet().unwrap();
        assert_eq!(battery.characteristic, BATTERY_LEVEL_UUID);
        assert_eq!(battery.data, vec![BATTERY_PERCENT]);

        let packets = heart_rate_packets(MockScenario::Rest, 120.0);
        let mean_gap = (packets.last().unwrap().0 - packets[0].0) / (packets.len() - 1) as f64;
        assert!((mean_gap - REPORT_INTERVAL_SECS).abs() < 0.02, "{mean_gap}");
    }

    #[test]
    fn rest_reports_every_beat() {
        let packets = heart_rate_packets(MockScenario::Rest, 300.0);
        let reported_secs: f64 = packets
            .iter()
            .flat_map(|(_, packet)| &packet.rr_intervals_ms)
            .sum::<f64>()
            / 1000.0;
        assert!((reported_secs - 300.0).abs() < 2.0, "{reported_secs}");
        assert!(
            packets
                .iter()
                .all(|(_, packet)| (55..=70).contains(&packet.bpm))
        );
    }

    #[test]
    fn rest_gives_a_plausible_hrv_through_the_live_session() {
        let session = LiveSession::new();
        let strap = MockStrap::simulated(MockScenario::Rest, SEED);
        let snapshot = std::iter::from_fn(|| strap.next_packet())
            .take_while(|packet| packet.at_secs <= 300.0)
            .filter(|packet| packet.characteristic == HEART_RATE_MEASUREMENT_UUID)
            .filter_map(|packet| session.ingest(packet.data, packet.at_secs))
            .last()
            .unwrap();

        let hrv = snapshot.hrv.unwrap();
        assert!((20.0..=80.0).contains(&hrv.rmssd), "{}", hrv.rmssd);
        assert!(hrv.beats_used * 10 >= hrv.beats_seen * 9);
    }

    #[test]
    fn workout_climbs_then_recovers() {
        let packets = heart_rate_packets(MockScenario::Workout, WORKOUT_CYCLE_SECS);
        let bpm_near = |secs: f64| {
            packets
                .iter()
                .find(|(at, _)| *at >= secs)
                .map(|(_, packet)| packet.bpm)
                .unwrap()
        };
        assert!(bpm_near(5.0) < 85);
        assert!(bpm_near(300.0) > 145);
        assert!(bpm_near(590.0) < 85);
    }

    #[test]
    fn whoop4_standard_withholds_and_clamps_intervals() {
        let packets = heart_rate_packets(MockScenario::Whoop4Standard, 300.0);
        let intervals_in = |from: f64, to: f64| -> Vec<f64> {
            packets
                .iter()
                .filter(|(at, _)| (from..to).contains(at))
                .flat_map(|(_, packet)| packet.rr_intervals_ms.clone())
                .collect()
        };

        assert!(intervals_in(0.0, WHOOP4_WARM_UP_SECS).is_empty());

        let after = intervals_in(WHOOP4_WARM_UP_SECS, 300.0);
        let beats = (300.0 - WHOOP4_WARM_UP_SECS) * REST_BPM / 60.0;
        let coverage = after.len() as f64 / beats;
        assert!((0.7..=0.9).contains(&coverage), "{coverage}");

        let floor_ms = f64::from(WHOOP4_FLOOR_RAW) / RR_UNITS_PER_MS;
        assert!(after.iter().filter(|&&rr| rr == floor_ms).count() >= 10);
    }

    #[test]
    fn replays_a_capture_from_its_first_record() {
        let strap = MockStrap::from_capture(
            "100.500 2A19 55\nnot a record\n101.000 2A37 0048\n102.250 2A37 10480004\n".to_owned(),
        );

        let packets: Vec<MockPacket> = std::iter::from_fn(|| strap.next_packet()).collect();

        assert_eq!(packets.len(), 3);
        assert_eq!(packets[0].at_secs, 0.0);
        assert_eq!(packets[0].characteristic, BATTERY_LEVEL_UUID);
        assert_eq!(packets[2].at_secs, 1.75);
        assert_eq!(packets[2].data, vec![0x10, 0x48, 0x00, 0x04]);
    }
}
