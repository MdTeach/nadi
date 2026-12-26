# Raw capture

Nadi records every characteristic value it receives, exactly as it arrived. This is the raw record: the source for settling open questions in this book and for test fixtures taken from real hardware.

## File format

Plain text, one record per line, three fields separated by single spaces.

```text
<unix seconds> <characteristic uuid> <hex bytes>
```

| Field | Format | Example |
|---|---|---|
| Time | Seconds since the [Unix epoch](https://en.wikipedia.org/wiki/Unix_time), three decimals. Phone clock at arrival. | `1798294187.471` |
| Characteristic | UUID as [Core Bluetooth](https://developer.apple.com/documentation/corebluetooth) prints it: 4 hex digits for standard ones, full form for vendor ones | `2A37` |
| Value | Lowercase hex, two digits per byte, no separators. Empty for an empty value. | `10480004` |

```text
1798294187.471 2A37 10480004
1798294188.469 2A37 1049f803
1798294190.102 2A19 5a
```

A line that does not parse is skipped by readers, never fatal. The format is text, not binary, so a capture can be read, diffed and pasted into a test without tooling.

## Where captures live

One file per connection, created when the strap connects:

```text
Documents/captures/nadi-<yyyyMMdd-HHmmss>Z.log
```

The timestamp in the name is UTC. Recording is always on while connected. The app declares the `bluetooth-central` background mode and keeps the screen awake while connected, so recording continues when the app is not in front. Before this was added, a capture on 2026-12-26 lost 192 s while the app was suspended. At one heart-rate packet per second a file grows by roughly 30 bytes per second, about 2.6 MB per day.

## Getting a capture off the phone

- **From the app.** The live screen shows the packet count and an Export button.
- **From the Files app.** Captures appear under On My iPhone → Nadi.
- **From a Mac**, with the phone connected by cable:

```sh
xcrun devicectl device copy from --device <udid> \
  --domain-type appDataContainer --domain-identifier <bundle id> \
  --source Documents/captures --destination ./captures
```

## Analysing a capture

```sh
cargo run -p nadi --example analyze_capture -- captures/<file>.log
```

It reports, for Heart Rate Measurement packets: the count, duration, mean and longest gap between packets, how many packets set each flag, a histogram of flag bytes, packet lengths and R-R counts per packet, and the observed heart-rate and R-R ranges.

## Not built yet

- Captures are never deleted or rotated.
- Captures are not replayed through the metrics automatically. That is the intended test loop: a new formula runs over old captures before it replaces the old one.
