# Heart Rate Measurement packet

The value of characteristic `0x2A37`, defined by the [Bluetooth Heart Rate Service specification](https://www.bluetooth.com/specifications/specs/heart-rate-service/). Every field below comes from that specification; what the WHOOP 4.0 actually sends is at the end.

## Layout

The packet is variable length. A flags byte, a [bit field](https://en.wikipedia.org/wiki/Bit_field), says which fields follow.

<figure class="diagram">
<svg viewBox="0 0 760 150" role="img" aria-label="Packet layout: one flags byte, then heart rate in one or two bytes, then an optional two-byte energy field, then zero or more two-byte R-R intervals.">
<rect class="d-box d-box-strong" x="18" y="40" width="92" height="56" rx="6"/>
<text class="d-title" x="64" y="65" text-anchor="middle">Flags</text>
<text class="d-sub" x="64" y="83" text-anchor="middle">1 byte</text>
<rect class="d-box" x="118" y="40" width="150" height="56" rx="6"/>
<text class="d-title" x="193" y="65" text-anchor="middle">Heart rate</text>
<text class="d-sub" x="193" y="83" text-anchor="middle">1 or 2 bytes</text>
<rect class="d-box d-box-optional" x="276" y="40" width="150" height="56" rx="6"/>
<text class="d-title" x="351" y="65" text-anchor="middle">Energy</text>
<text class="d-sub" x="351" y="83" text-anchor="middle">2 bytes</text>
<rect class="d-box d-box-optional" x="434" y="40" width="110" height="56" rx="6"/>
<text class="d-title" x="489" y="65" text-anchor="middle">R-R</text>
<text class="d-sub" x="489" y="83" text-anchor="middle">2 bytes</text>
<rect class="d-box d-box-optional" x="552" y="40" width="110" height="56" rx="6"/>
<text class="d-title" x="607" y="65" text-anchor="middle">R-R</text>
<text class="d-sub" x="607" y="83" text-anchor="middle">2 bytes</text>
<text class="d-title" x="702" y="74" text-anchor="middle">…</text>
<text class="d-edge" x="18" y="26">byte 0</text>
<text class="d-edge" x="193" y="122" text-anchor="middle">width set by bit 0</text>
<text class="d-edge" x="351" y="122" text-anchor="middle">only if bit 3</text>
<text class="d-edge" x="548" y="122" text-anchor="middle">only if bit 4, repeated to the end</text>
</svg>
<figcaption>Solid boxes are always present. Dashed boxes appear only when their flag bit is set.</figcaption>
</figure>

| Order | Field | Size | Present when | Meaning |
|---|---|---|---|---|
| 1 | Flags | 1 byte | Always | See below |
| 2 | Heart rate | 1 or 2 bytes | Always | bpm. `u8` if flag bit 0 is clear, `u16` if set |
| 3 | Energy expended | 2 bytes | Flag bit 3 set | `u16`, kilojoules since last reset |
| 4 | R-R intervals | 2 bytes each, repeated | Flag bit 4 set | `u16` each, in units of 1/1024 s, oldest first |

## Flags

| Bit | Mask | Meaning | Used by Nadi |
|---|---|---|---|
| 0 | `0x01` | Heart rate is `u16` (else `u8`) | Yes |
| 1 | `0x02` | Sensor contact detected | Decoded, not acted on |
| 2 | `0x04` | Sensor contact feature supported | Decoded, not acted on |
| 3 | `0x08` | Energy expended field present | Decoded, not acted on |
| 4 | `0x10` | R-R intervals present | Yes |
| 5 to 7 | | Reserved | No |

## R-R conversion

\\[ \text{rr\_ms} = \frac{\text{raw}}{1024} \times 1000 \\]

A raw value of `0x0400` (1024) is exactly 1000 ms.

The number of intervals is not stated in the packet. It is whatever fits in the remaining bytes, divided by two. A trailing odd byte is ignored.

## Worked examples

| Bytes | Flags | Decoded |
|---|---|---|
| `00 48` | none | 72 bpm, no intervals |
| `11 48 00 00 04 00 02` | `u16` rate, R-R present | 72 bpm, intervals 1000 ms and 500 ms |
| `18 3C 34 12 00 04` | energy present, R-R present | 60 bpm, energy 4660 kJ, interval 1000 ms |
| `06 3C` | contact supported and detected | 60 bpm, sensor contact detected |
| `10 3C` | R-R present | 60 bpm, R-R flag set but no intervals in this packet |
| `01 48` | `u16` rate | Rejected: one byte short |
| `08 3C 34` | energy present | Rejected: energy field truncated |
| *(empty)* | | Rejected |

## Sensor contact

Bits 1 and 2 are read together.

| Bit 2 (supported) | Bit 1 (detected) | Meaning |
|---|---|---|
| 0 | any | The sensor does not report contact |
| 1 | 0 | Contact supported, not detected |
| 1 | 1 | Contact supported and detected |

## Decoded but not acted on

- **Sensor contact.** Shown in the packet inspector on the live screen. A reading taken without skin contact still enters smoothing and HRV. Discarding those readings is a likely improvement.
- **Energy expended.** Decoded and shown, not stored or used.

## On the WHOOP 4.0

From one [raw capture](capture.md) on 2026-12-26: 23 packets over 21 s, heart rate 109 to 116 bpm, strap worn while moving. The sample is small; repeat at rest and overnight before relying on the proportions.

| Observation | Result |
|---|---|
| Flag bytes seen | Only `0x00` (12 packets) and `0x10` (11 packets) |
| Heart rate width | Always `u8` |
| Sensor contact | Never reported: bit 2 is always clear |
| Energy expended | Never present |
| R-R intervals | Present in 11 of 23 packets, 1 to 4 per packet, 18 in total |
| Packet length | 2, 4, 6, 8 or 10 bytes |

Example packets from that capture:

```text
0074                    116 bpm, no R-R
1073fd03                115 bpm, R-R 997 ms
106e1202e40245014501    110 bpm, R-R 518, 723, 317, 317 ms
```

### R-R intervals are incomplete and noisy

- **Incomplete.** At about 112 bpm, 21 s holds roughly 39 beats. The strap sent 18 intervals, under half. The first five packets carried none.
- **Noisy.** Intervals ranged from 317 to 2034 ms while the reported heart rate implied about 535 ms. A 997 ms interval arrived in a packet reporting 115 bpm.

### At rest

A second capture the same day, seated and still: 91 packets over 86 s, heart rate 68 to 86 bpm.

| Observation | Result |
|---|---|
| Warm-up | Almost no intervals for the first 30 s after connecting (2 in 32 packets) |
| After warm-up | 59 intervals in 56 s, where the heart rate implies about 74 beats |
| Agreement with heart rate | 31 of 61 intervals within 20% of the interval the reported heart rate implies |
| Repeated low value | Raw `0x0145` (317.4 ms) appears 7 times, and is the minimum in every capture |
| Repeated high value | Raw `0x0927` (2288.1 ms) appears twice, and is the maximum in two captures |

The repeated extremes look like a floor and a ceiling the strap clamps to. That is an inference from three short captures, not established.

So on this service the intervals are not a gap-free beat series, moving or at rest. See [Heart rate variability](../metrics/hrv.md) for what this does to the result.
