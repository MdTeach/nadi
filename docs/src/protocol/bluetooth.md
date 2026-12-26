# Bluetooth services

The strap is a Bluetooth Low Energy peripheral. The phone is the central. Data is organised as *services*, each holding *characteristics*. A characteristic is a small value the central can read, write, or subscribe to. A subscription delivers a *notification* each time the value changes.

## Services on the WHOOP 4.0

| Service | UUID | Used by Nadi | Status |
|---|---|---|---|
| Heart Rate | `0x180D` | Yes | **Verified** present on our strap |
| Battery | `0x180F` | Yes | **Verified** present on our strap |
| WHOOP custom | `61080001-8d6d-82b8-614a-1c8cb0f8dcc6` | Not yet | **Reported** (bWanShiTong, NOOP) |

## Characteristics Nadi uses

| Characteristic | UUID | Access | Value | Status |
|---|---|---|---|---|
| Heart Rate Measurement | `0x2A37` | Notify | See [packet layout](heart-rate-measurement.md) | **Verified** |
| Battery Level | `0x2A19` | Read, notify | One `u8`, percent 0 to 100 | **Verified** |

## Connection sequence

1. List peripherals the system already holds a connection to that expose `0x180D`. A connected strap does not advertise, so a scan alone would miss it.
2. Scan without a service filter. Keep a peripheral if it advertises `0x180D`, advertises the WHOOP custom service, or has "whoop" in its name (**Chosen**).
3. Connect, then discover `0x180D` and `0x180F`.
4. Subscribe to `0x2A37`. Read and subscribe to `0x2A19`.

No pairing or bonding is requested. The standard heart-rate service delivers data without it.

## Verified

- **2026-12-26, iPhone 16e, WHOOP 4.0.** The strap appeared in the scan list, connected, and delivered `0x2A37` notifications that decoded to a plausible live heart rate.
- **2026-12-26, same devices.** A [raw capture](capture.md) recorded `0x2A37` notifications at a mean gap of 0.96 s (longest 1.05 s) and two `0x2A19` values.

## Open questions

- Does the strap need "heart rate broadcast" enabled in the official app for `0x180D` to work? bWanShiTong's write-up suggests so; NOOP's notes say no. It worked on our strap, whose prior setting is **Unknown**.
- `0x2A19` returned `0x64` (100) on first read, then `0x55` (85) 0.4 s later (**Verified** 2026-12-26). Which is the true level, and why the first differs, is **Unknown**.
