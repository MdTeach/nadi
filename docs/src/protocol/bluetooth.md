# Bluetooth services

The strap is a [Bluetooth Low Energy](https://en.wikipedia.org/wiki/Bluetooth_Low_Energy) peripheral. The phone is the central. Data is organised as *services*, each holding *characteristics*. A characteristic is a small value the central can read, write, or subscribe to. A subscription delivers a *notification* each time the value changes.

## Services on the WHOOP 4.0

| Service | UUID | Used by Nadi | Defined by |
|---|---|---|---|
| Heart Rate | `0x180D` | Yes | [Bluetooth Heart Rate Service](https://www.bluetooth.com/specifications/specs/heart-rate-service/) |
| Battery | `0x180F` | Yes | [Bluetooth Battery Service](https://www.bluetooth.com/specifications/specs/battery-service/) |
| WHOOP custom | `61080001-8d6d-82b8-614a-1c8cb0f8dcc6` | Not yet | WHOOP; described by [bWanShiTong](https://github.com/bWanShiTong/reverse-engineering-whoop-post) and [NOOP](https://github.com/muftiarfan/noop/blob/main/docs/BLE_REVERSE_ENGINEERING.md) |

## Characteristics Nadi uses

| Characteristic | UUID | Access | Value |
|---|---|---|---|
| Heart Rate Measurement | `0x2A37` | Notify | See [packet layout](heart-rate-measurement.md) |
| Battery Level | `0x2A19` | Read, notify | One `u8`, percent 0 to 100 |

## Connection sequence

1. List peripherals the system already holds a connection to that expose `0x180D`. A connected strap does not advertise, so a scan alone would miss it.
2. Scan without a service filter. Keep a peripheral if it advertises `0x180D`, advertises the WHOOP custom service, or has "whoop" in its name.
3. Connect, then discover `0x180D` and `0x180F`.
4. Subscribe to `0x2A37`. Read and subscribe to `0x2A19`.

No pairing or bonding is requested. The standard heart-rate service delivers data without it.

## Observed

- **2026-12-26.** The strap appeared in the scan list, connected, and delivered `0x2A37` notifications that decoded to a plausible live heart rate.
- **2026-12-26.** A [raw capture](capture.md) recorded `0x2A37` notifications at a mean gap of 0.96 s (longest 1.05 s) and two `0x2A19` values.

## Open questions

- Does the strap need "heart rate broadcast" enabled in the official app for `0x180D` to work? [bWanShiTong's write-up](https://github.com/bWanShiTong/reverse-engineering-whoop-post) suggests so; [NOOP's notes](https://github.com/muftiarfan/noop/blob/main/docs/BLE_REVERSE_ENGINEERING.md) say no. It worked in testing, on a strap whose prior setting is not known.
- `0x2A19` returned `0x64` (100) on first read, then `0x55` (85) 0.4 s later, on 2026-12-26. Which is the true level, and why the first differs, is not known.
