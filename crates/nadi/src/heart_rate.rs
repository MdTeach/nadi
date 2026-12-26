const FLAG_BPM_IS_U16: u8 = 0x01;
const FLAG_ENERGY_PRESENT: u8 = 0x08;
const FLAG_RR_PRESENT: u8 = 0x10;
const ENERGY_FIELD_LEN: usize = 2;
/// The spec encodes R-R intervals in units of 1/1024 s.
const RR_UNITS_PER_SECOND: f64 = 1024.0;

/// One notification from the standard Bluetooth Heart Rate Measurement characteristic (0x2A37).
#[derive(Debug, Clone, PartialEq)]
pub struct HeartRateMeasurement {
    pub bpm: u16,
    pub rr_intervals_ms: Vec<f64>,
}

impl HeartRateMeasurement {
    pub fn parse(data: &[u8]) -> Option<Self> {
        let (&flags, rest) = data.split_first()?;

        let (bpm, rest) = if flags & FLAG_BPM_IS_U16 != 0 {
            let (bpm, rest) = rest.split_first_chunk::<2>()?;
            (u16::from_le_bytes(*bpm), rest)
        } else {
            let (&bpm, rest) = rest.split_first()?;
            (u16::from(bpm), rest)
        };

        let rest = if flags & FLAG_ENERGY_PRESENT != 0 {
            rest.get(ENERGY_FIELD_LEN..).unwrap_or_default()
        } else {
            rest
        };

        let rr_intervals_ms = if flags & FLAG_RR_PRESENT != 0 {
            rest.chunks_exact(2)
                .map(|raw| f64::from(u16::from_le_bytes([raw[0], raw[1]])))
                .map(|units| units / RR_UNITS_PER_SECOND * 1000.0)
                .collect()
        } else {
            Vec::new()
        };

        Some(Self {
            bpm,
            rr_intervals_ms,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_eight_bit_heart_rate_without_intervals() {
        let parsed = HeartRateMeasurement::parse(&[0x00, 72]).unwrap();
        assert_eq!(parsed.bpm, 72);
        assert!(parsed.rr_intervals_ms.is_empty());
    }

    #[test]
    fn parses_sixteen_bit_heart_rate_with_intervals() {
        let parsed =
            HeartRateMeasurement::parse(&[0x11, 0x48, 0x00, 0x00, 0x04, 0x00, 0x02]).unwrap();
        assert_eq!(parsed.bpm, 72);
        assert_eq!(parsed.rr_intervals_ms, vec![1000.0, 500.0]);
    }

    #[test]
    fn skips_energy_expended_field() {
        let parsed = HeartRateMeasurement::parse(&[0x18, 60, 0xAA, 0xBB, 0x00, 0x04]).unwrap();
        assert_eq!(parsed.bpm, 60);
        assert_eq!(parsed.rr_intervals_ms, vec![1000.0]);
    }

    #[test]
    fn rejects_empty_and_truncated_data() {
        assert_eq!(HeartRateMeasurement::parse(&[]), None);
        assert_eq!(HeartRateMeasurement::parse(&[0x01, 0x48]), None);
    }
}
