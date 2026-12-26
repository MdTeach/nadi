//! The raw record: every characteristic value the app receives, as it arrived.
//!
//! One record per line: `<unix seconds> <characteristic uuid> <hex bytes>`.

use std::{collections::BTreeMap, fmt::Write};

use crate::heart_rate::{HeartRateMeasurement, SensorContact};

pub const HEART_RATE_MEASUREMENT_UUID: &str = "2A37";
const FIELD_SEPARATOR: char = ' ';

#[derive(Debug, Clone, PartialEq)]
pub struct CaptureRecord {
    pub at_secs: f64,
    pub characteristic: String,
    pub data: Vec<u8>,
}

impl CaptureRecord {
    pub fn to_line(&self) -> String {
        let mut line = format!("{:.3} {} ", self.at_secs, self.characteristic);
        for byte in &self.data {
            write!(line, "{byte:02x}").expect("writing to a String cannot fail");
        }
        line
    }

    pub fn parse_line(line: &str) -> Option<Self> {
        let mut fields = line.trim_end().split(FIELD_SEPARATOR);
        let at_secs = fields.next()?.parse().ok()?;
        let characteristic = fields.next()?.to_owned();
        let hex = fields.next().unwrap_or_default();
        if fields.next().is_some() || !hex.is_ascii() || !hex.len().is_multiple_of(2) {
            return None;
        }
        let data = (0..hex.len())
            .step_by(2)
            .map(|i| u8::from_str_radix(&hex[i..i + 2], 16).ok())
            .collect::<Option<_>>()?;

        Some(Self {
            at_secs,
            characteristic,
            data,
        })
    }
}

/// Formats one received characteristic value as a capture line, without a trailing newline.
#[uniffi::export]
pub fn format_capture_line(at_secs: f64, characteristic: String, data: Vec<u8>) -> String {
    CaptureRecord {
        at_secs,
        characteristic,
        data,
    }
    .to_line()
}

/// What a capture says about the strap's Heart Rate Measurement notifications.
#[derive(Debug, Clone, Default, PartialEq)]
pub struct HeartRateCaptureSummary {
    pub packets: usize,
    pub malformed: usize,
    pub duration_secs: f64,
    pub mean_gap_secs: f64,
    pub max_gap_secs: f64,
    pub packets_by_flags: BTreeMap<u8, usize>,
    pub packets_by_len: BTreeMap<usize, usize>,
    pub bpm_u16_packets: usize,
    pub contact_supported_packets: usize,
    pub contact_detected_packets: usize,
    pub energy_packets: usize,
    pub rr_flag_packets: usize,
    pub packets_by_rr_count: BTreeMap<usize, usize>,
    pub rr_total: usize,
    pub bpm_range: Option<(u16, u16)>,
    pub rr_range_ms: Option<(f64, f64)>,
}

pub fn summarize_heart_rate(records: &[CaptureRecord]) -> HeartRateCaptureSummary {
    let mut summary = HeartRateCaptureSummary::default();
    let mut previous_at = None;
    let mut first_at = None;

    for record in records.iter().filter(|record| {
        record
            .characteristic
            .eq_ignore_ascii_case(HEART_RATE_MEASUREMENT_UUID)
    }) {
        let Some(packet) = HeartRateMeasurement::parse(&record.data) else {
            summary.malformed += 1;
            continue;
        };

        summary.packets += 1;
        *summary.packets_by_flags.entry(packet.flags).or_default() += 1;
        *summary.packets_by_len.entry(record.data.len()).or_default() += 1;
        *summary
            .packets_by_rr_count
            .entry(packet.rr_intervals_ms.len())
            .or_default() += 1;
        summary.bpm_u16_packets += usize::from(packet.bpm_is_u16);
        summary.energy_packets += usize::from(packet.energy_expended_kj.is_some());
        summary.rr_flag_packets += usize::from(packet.rr_present);
        summary.rr_total += packet.rr_intervals_ms.len();
        match packet.sensor_contact {
            SensorContact::NotSupported => {}
            SensorContact::NotDetected => summary.contact_supported_packets += 1,
            SensorContact::Detected => {
                summary.contact_supported_packets += 1;
                summary.contact_detected_packets += 1;
            }
        }

        summary.bpm_range = Some(match summary.bpm_range {
            Some((low, high)) => (low.min(packet.bpm), high.max(packet.bpm)),
            None => (packet.bpm, packet.bpm),
        });
        for &rr in &packet.rr_intervals_ms {
            summary.rr_range_ms = Some(match summary.rr_range_ms {
                Some((low, high)) => (low.min(rr), high.max(rr)),
                None => (rr, rr),
            });
        }

        if let Some(previous) = previous_at {
            summary.max_gap_secs = summary.max_gap_secs.max(record.at_secs - previous);
        }
        previous_at = Some(record.at_secs);
        first_at.get_or_insert(record.at_secs);
    }

    if let (Some(first), Some(last)) = (first_at, previous_at) {
        summary.duration_secs = last - first;
        if summary.packets > 1 {
            summary.mean_gap_secs = summary.duration_secs / (summary.packets - 1) as f64;
        }
    }
    summary
}

#[cfg(test)]
mod tests {
    use super::*;

    fn record(at_secs: f64, data: &[u8]) -> CaptureRecord {
        CaptureRecord {
            at_secs,
            characteristic: HEART_RATE_MEASUREMENT_UUID.to_owned(),
            data: data.to_vec(),
        }
    }

    #[test]
    fn line_round_trips() {
        let original = record(1_798_294_187.471, &[0x10, 0x48, 0x00, 0x04]);
        let line = original.to_line();
        assert_eq!(line, "1798294187.471 2A37 10480004");
        assert_eq!(CaptureRecord::parse_line(&line), Some(original));
    }

    #[test]
    fn empty_value_round_trips() {
        let original = record(5.0, &[]);
        assert_eq!(
            CaptureRecord::parse_line(&original.to_line()),
            Some(original)
        );
    }

    #[test]
    fn rejects_malformed_lines() {
        for line in [
            "",
            "x 2A37 00",
            "1.0",
            "1.0 2A37 0",
            "1.0 2A37 zz",
            "1.0 2A37 00 extra",
        ] {
            assert_eq!(CaptureRecord::parse_line(line), None, "{line:?}");
        }
    }

    #[test]
    fn summarizes_flags_gaps_and_intervals() {
        let records = [
            record(10.0, &[0x10, 60, 0x00, 0x04]),
            record(11.0, &[0x10, 62]),
            record(13.0, &[0x16, 64, 0x00, 0x04, 0x00, 0x02]),
            record(14.0, &[]),
            CaptureRecord {
                characteristic: "2A19".to_owned(),
                ..record(15.0, &[90])
            },
        ];

        let summary = summarize_heart_rate(&records);

        assert_eq!(summary.packets, 3);
        assert_eq!(summary.malformed, 1);
        assert_eq!(summary.duration_secs, 3.0);
        assert_eq!(summary.mean_gap_secs, 1.5);
        assert_eq!(summary.max_gap_secs, 2.0);
        assert_eq!(
            summary.packets_by_flags,
            BTreeMap::from([(0x10, 2), (0x16, 1)])
        );
        assert_eq!(
            summary.packets_by_rr_count,
            BTreeMap::from([(0, 1), (1, 1), (2, 1)])
        );
        assert_eq!(summary.rr_flag_packets, 3);
        assert_eq!(summary.rr_total, 3);
        assert_eq!(summary.contact_detected_packets, 1);
        assert_eq!(summary.bpm_range, Some((60, 64)));
        assert_eq!(summary.rr_range_ms, Some((500.0, 1000.0)));
    }
}
