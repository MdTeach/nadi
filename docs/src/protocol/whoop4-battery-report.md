# WHOOP 4.0 battery report

The strap announces its battery level, cell voltage and charging state on the event characteristic of its [custom channel](whoop4-custom-channel.md), `61080004-8d6d-82b8-614a-1c8cb0f8dcc6`. It does so unprompted: subscribing to the characteristic is enough, and Nadi writes nothing to the strap.

The field offsets below follow the [noop project's protocol notes](https://github.com/muftiarfan/noop/blob/main/docs/PROTOCOL.md) and were checked against one strap on 2026-12-29: 80 event frames over 62 minutes, of which 28 were battery reports, 25 of them sent on the charger.

## Event frame

Every notification on the characteristic held one whole frame.

| Offset | Type | Field |
|---|---|---|
| 0 | `u8` | Start of frame, always `0xAA` |
| 1 | `u16` | Frame length minus 4 |
| 3 | `u8` | Checksum of the length field. Nadi does not check it. |
| 4 | `u8` | Packet type. `48` is an event. |
| 5 | `u8` | Sequence number |
| 6 | `u8` | Event number |
| 7 | `u8` | `0x00` in every frame seen |
| 8 | `u32` | Strap clock, in seconds. Its epoch is not known. |
| 12 | `u16` | Not decoded |
| 14 | `u16` | Length of the event body |
| 16 | | Event body |
| last 4 | `u32` | [CRC-32](https://en.wikipedia.org/wiki/Cyclic_redundancy_check#CRC-32_algorithm) of the bytes from offset 4 up to the checksum, with the parameters [zlib](https://www.zlib.net/manual.html#Checksum) uses |

All 80 frames had a matching CRC-32 and length. The strap clock advanced 3021 s between two reports that arrived 3020 s apart.

## Battery events

| Event | Frame length | Meaning |
|---|---|---|
| `3` | 40 | Battery report |
| `7` | 20 | Charging started |
| `8` | 20 | Charging stopped |
| `63` | 48 | Follows every battery report. Noop names it extended battery information. Not decoded. |

Events `7` and `8` have an empty body. The strap sent `7` at the moment it was placed on the charger and `8` when it was taken off.

## Battery report body

| Offset | Type | Field |
|---|---|---|
| 17 | `u16` | State of charge, in tenths of a percent |
| 21 | `u16` | Cell voltage, in millivolts |
| 26 | `u8` | Bit 0 is set while charging |

The remaining body bytes are not decoded.

Example, sent off the charger while [Battery Level](bluetooth.md) read 85:

```text
aa 24 00 fa 30 69 03 00 61 e3 e1 01 10 7a 14 00
02 57 03 00 00 6e 10 00 00 00 00 0c 11 03 00 23
00 00 00 00 50 47 ed 44
```

- Offset 6 is `0x03`, a battery report.
- Offset 17 is `0x0357` = 855, so 85.5%.
- Offset 21 is `0x106e` = 4206 mV.
- Offset 26 is `0x00`, not charging.

## Observed behaviour

- **Rounding.** Battery Level reads as the state of charge rounded down: 85.5% came with a Battery Level of 85. In 24 of 28 reports the next Battery Level read, up to a minute later, equalled the rounded-down figure. The other four were reports ending in .9 on the charger, where the next read was one higher. Nadi rounds down.
- **Cadence off the charger.** Reports arrived about 10 minutes apart (08:44:34 and 08:55:09 local time). Battery Level itself notifies only when its value changes, so Nadi also reads it once a minute.
- **Cadence on the charger.** A report followed 15 s after event `7`, then one every 30 s for 8 minutes, then one every 60 s. State of charge rose from 85.6% to 93.2% in 16 minutes.
- **Voltage on the charger.** For the first 8 minutes, successive reports alternated between about 4.40 V and a lower value that climbed from 4.24 V to 4.30 V. Off the charger the cell read 4.20 V to 4.30 V.
- **Seating.** One second after the first charging report the strap sent event `8` and then event `7` again, as the charger settled into place.

## Open questions

- What the bytes after offset 26 hold, and what event `63` adds.
- The epoch of the strap clock at offset 8, and the meaning of the `u16` at offset 12.
- Whether the strap sends these events to every phone or only to one it has bonded with. Nadi did not start pairing, and iOS does not say whether a bond exists.
