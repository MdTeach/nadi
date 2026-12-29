const START_OF_FRAME: u8 = 0xAA;
const PACKET_TYPE_EVENT: u8 = 48;
const EVENT_BATTERY_LEVEL: u8 = 3;
const EVENT_CHARGING_ON: u8 = 7;
const EVENT_CHARGING_OFF: u8 = 8;
const PACKET_TYPE_OFFSET: usize = 4;
const EVENT_OFFSET: usize = 6;
const CHARGE_TENTHS_OFFSET: usize = 17;
const MILLIVOLTS_OFFSET: usize = 21;
const CHARGING_OFFSET: usize = 26;
const CRC_LEN: usize = 4;

/// What a WHOOP 4.0 event frame says about the battery.
#[derive(Debug, Clone, Copy, PartialEq, uniffi::Enum)]
pub enum BatteryEvent {
    /// The periodic battery report.
    Level {
        percent: f64,
        millivolts: u16,
        charging: bool,
    },
    ChargingStarted,
    ChargingStopped,
}

/// Decodes one frame from the WHOOP 4.0 event characteristic, or `None` when it is not about the battery.
#[uniffi::export]
pub fn parse_battery_event(data: Vec<u8>) -> Option<BatteryEvent> {
    let body_end = data.len().checked_sub(CRC_LEN)?;
    if data.first() != Some(&START_OF_FRAME) || *data.get(PACKET_TYPE_OFFSET)? != PACKET_TYPE_EVENT
    {
        return None;
    }
    let sent_crc = u32::from_le_bytes(*data[body_end..].first_chunk()?);
    if crc32(data.get(PACKET_TYPE_OFFSET..body_end)?) != sent_crc {
        return None;
    }
    match *data.get(EVENT_OFFSET)? {
        EVENT_BATTERY_LEVEL => {
            let u16_at = |offset: usize| {
                let bytes = data.get(offset..body_end)?.first_chunk::<2>()?;
                Some(u16::from_le_bytes(*bytes))
            };
            let charging = *data
                .get(CHARGING_OFFSET)
                .filter(|_| CHARGING_OFFSET < body_end)?;
            Some(BatteryEvent::Level {
                percent: f64::from(u16_at(CHARGE_TENTHS_OFFSET)?) / 10.0,
                millivolts: u16_at(MILLIVOLTS_OFFSET)?,
                charging: charging & 1 != 0,
            })
        }
        EVENT_CHARGING_ON => Some(BatteryEvent::ChargingStarted),
        EVENT_CHARGING_OFF => Some(BatteryEvent::ChargingStopped),
        _ => None,
    }
}

/// CRC-32 as used by zlib, which closes every WHOOP 4.0 frame.
fn crc32(bytes: &[u8]) -> u32 {
    let mut crc = u32::MAX;
    for &byte in bytes {
        crc ^= u32::from(byte);
        for _ in 0..8 {
            crc = (crc >> 1) ^ (0xEDB8_8320 & (crc & 1).wrapping_neg());
        }
    }
    !crc
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Sent unprompted by a WHOOP 4.0 on 2026-12-29 while its standard battery level read 85.
    const BATTERY_FRAME: [u8; 40] = [
        0xaa, 0x24, 0x00, 0xfa, 0x30, 0x69, 0x03, 0x00, 0x61, 0xe3, 0xe1, 0x01, 0x10, 0x7a, 0x14,
        0x00, 0x02, 0x57, 0x03, 0x00, 0x00, 0x6e, 0x10, 0x00, 0x00, 0x00, 0x00, 0x0c, 0x11, 0x03,
        0x00, 0x23, 0x00, 0x00, 0x00, 0x00, 0x50, 0x47, 0xed, 0x44,
    ];

    fn frame(event: u8, payload: &[u8]) -> Vec<u8> {
        let mut data = vec![START_OF_FRAME, 0, 0, 0, PACKET_TYPE_EVENT, 1, event];
        data.extend_from_slice(payload);
        let crc = crc32(&data[PACKET_TYPE_OFFSET..]);
        data.extend_from_slice(&crc.to_le_bytes());
        data
    }

    #[test]
    fn decodes_a_captured_battery_report() {
        assert_eq!(
            parse_battery_event(BATTERY_FRAME.to_vec()),
            Some(BatteryEvent::Level {
                percent: 85.5,
                millivolts: 4206,
                charging: false
            })
        );
    }

    #[test]
    fn reads_the_charging_bit() {
        let mut payload = BATTERY_FRAME[EVENT_OFFSET + 1..BATTERY_FRAME.len() - CRC_LEN].to_vec();
        payload[CHARGING_OFFSET - EVENT_OFFSET - 1] = 1;
        let Some(BatteryEvent::Level { charging, .. }) =
            parse_battery_event(frame(EVENT_BATTERY_LEVEL, &payload))
        else {
            panic!("expected a battery report");
        };
        assert!(charging);
    }

    #[test]
    fn decodes_charging_events() {
        assert_eq!(
            parse_battery_event(frame(EVENT_CHARGING_ON, &[0; 8])),
            Some(BatteryEvent::ChargingStarted)
        );
        assert_eq!(
            parse_battery_event(frame(EVENT_CHARGING_OFF, &[0; 8])),
            Some(BatteryEvent::ChargingStopped)
        );
    }

    #[test]
    fn rejects_a_corrupt_or_unrelated_frame() {
        let mut corrupt = BATTERY_FRAME.to_vec();
        corrupt[20] ^= 0xff;
        assert_eq!(parse_battery_event(corrupt), None);
        assert_eq!(parse_battery_event(frame(63, &[0; 30])), None);
        assert_eq!(
            parse_battery_event(frame(EVENT_BATTERY_LEVEL, &[0; 4])),
            None
        );
        assert_eq!(parse_battery_event(vec![0xaa, 0x01]), None);
    }
}
