const FLAG_BPM_IS_U16: u8 = 0x01;
const FLAG_CONTACT_DETECTED: u8 = 0x02;
const FLAG_CONTACT_SUPPORTED: u8 = 0x04;
const FLAG_ENERGY_PRESENT: u8 = 0x08;
const FLAG_RR_PRESENT: u8 = 0x10;
/// The spec encodes R-R intervals in units of 1/1024 s.
const RR_UNITS_PER_SECOND: f64 = 1024.0;

/// Whether the sensor reports touching skin.
#[derive(Debug, Clone, Copy, PartialEq, Eq, uniffi::Enum)]
pub enum SensorContact {
    NotSupported,
    NotDetected,
    Detected,
}

/// One notification from the standard Bluetooth Heart Rate Measurement characteristic (0x2A37).
#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct HeartRateMeasurement {
    pub flags: u8,
    pub bpm: u16,
    pub bpm_is_u16: bool,
    pub sensor_contact: SensorContact,
    pub energy_expended_kj: Option<u16>,
    pub rr_present: bool,
    pub rr_intervals_ms: Vec<f64>,
}

impl HeartRateMeasurement {
    pub fn parse(data: &[u8]) -> Option<Self> {
        let (&flags, rest) = data.split_first()?;

        let bpm_is_u16 = flags & FLAG_BPM_IS_U16 != 0;
        let (bpm, rest) = if bpm_is_u16 {
            let (bpm, rest) = rest.split_first_chunk::<2>()?;
            (u16::from_le_bytes(*bpm), rest)
        } else {
            let (&bpm, rest) = rest.split_first()?;
            (u16::from(bpm), rest)
        };

        let (energy_expended_kj, rest) = if flags & FLAG_ENERGY_PRESENT != 0 {
            let (energy, rest) = rest.split_first_chunk::<2>()?;
            (Some(u16::from_le_bytes(*energy)), rest)
        } else {
            (None, rest)
        };

        let rr_present = flags & FLAG_RR_PRESENT != 0;
        let rr_intervals_ms = if rr_present {
            rest.chunks_exact(2)
                .map(|raw| f64::from(u16::from_le_bytes([raw[0], raw[1]])))
                .map(|units| units / RR_UNITS_PER_SECOND * 1000.0)
                .collect()
        } else {
            Vec::new()
        };

        let sensor_contact = match (
            flags & FLAG_CONTACT_SUPPORTED != 0,
            flags & FLAG_CONTACT_DETECTED != 0,
        ) {
            (false, _) => SensorContact::NotSupported,
            (true, false) => SensorContact::NotDetected,
            (true, true) => SensorContact::Detected,
        };

        Some(Self {
            flags,
            bpm,
            bpm_is_u16,
            sensor_contact,
            energy_expended_kj,
            rr_present,
            rr_intervals_ms,
        })
    }
}

/// Decodes one Heart Rate Measurement value, or `None` when it is malformed.
#[uniffi::export]
pub fn parse_heart_rate_measurement(data: Vec<u8>) -> Option<HeartRateMeasurement> {
    HeartRateMeasurement::parse(&data)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_eight_bit_heart_rate_without_intervals() {
        let parsed = HeartRateMeasurement::parse(&[0x00, 72]).unwrap();
        assert_eq!(parsed.bpm, 72);
        assert!(!parsed.bpm_is_u16);
        assert!(!parsed.rr_present);
        assert!(parsed.rr_intervals_ms.is_empty());
    }

    #[test]
    fn parses_sixteen_bit_heart_rate_with_intervals() {
        let parsed =
            HeartRateMeasurement::parse(&[0x11, 0x48, 0x00, 0x00, 0x04, 0x00, 0x02]).unwrap();
        assert_eq!(parsed.bpm, 72);
        assert!(parsed.bpm_is_u16);
        assert_eq!(parsed.rr_intervals_ms, vec![1000.0, 500.0]);
    }

    #[test]
    fn reads_energy_expended_field() {
        let parsed = HeartRateMeasurement::parse(&[0x18, 60, 0x34, 0x12, 0x00, 0x04]).unwrap();
        assert_eq!(parsed.bpm, 60);
        assert_eq!(parsed.energy_expended_kj, Some(0x1234));
        assert_eq!(parsed.rr_intervals_ms, vec![1000.0]);
    }

    #[test]
    fn reads_sensor_contact_bits() {
        let contact = |flags| {
            HeartRateMeasurement::parse(&[flags, 60])
                .unwrap()
                .sensor_contact
        };
        assert_eq!(contact(0x00), SensorContact::NotSupported);
        assert_eq!(contact(0x02), SensorContact::NotSupported);
        assert_eq!(contact(0x04), SensorContact::NotDetected);
        assert_eq!(contact(0x06), SensorContact::Detected);
    }

    #[test]
    fn distinguishes_absent_intervals_from_an_empty_list() {
        let parsed = HeartRateMeasurement::parse(&[0x10, 60]).unwrap();
        assert!(parsed.rr_present);
        assert!(parsed.rr_intervals_ms.is_empty());
    }

    #[test]
    fn rejects_empty_and_truncated_data() {
        assert_eq!(HeartRateMeasurement::parse(&[]), None);
        assert_eq!(HeartRateMeasurement::parse(&[0x01, 0x48]), None);
        assert_eq!(HeartRateMeasurement::parse(&[0x08, 60, 0x34]), None);
    }
}
