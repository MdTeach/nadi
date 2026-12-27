# What it sends

The strap speaks over two Bluetooth channels. One follows a public standard that any heart-rate monitor uses. The other is WHOOP's own.

<figure class="diagram">
<svg viewBox="0 0 800 232" role="img" aria-label="The strap has two Bluetooth channels. The standard heart-rate channel carries live heart rate, beat intervals and battery. The WHOOP custom channel carries stored history, the raw sensor stream and events.">
<defs><marker id="arrow-channels" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto-start-reverse"><path class="d-head" d="M0 0 L10 5 L0 10 z"/></marker></defs>
<rect class="d-box" x="16" y="24" width="128" height="184" rx="8"/>
<text class="d-title" x="80" y="111" text-anchor="middle">Strap</text>
<text class="d-sub" x="80" y="129" text-anchor="middle">WHOOP 4.0</text>
<rect class="d-box" x="420" y="24" width="364" height="80" rx="8"/>
<text class="d-title" x="602" y="59" text-anchor="middle">Standard heart-rate channel</text>
<text class="d-sub" x="602" y="78" text-anchor="middle">live heart rate, beat intervals, battery</text>
<rect class="d-box" x="420" y="128" width="364" height="80" rx="8"/>
<text class="d-title" x="602" y="163" text-anchor="middle">WHOOP custom channel</text>
<text class="d-sub" x="602" y="182" text-anchor="middle">stored history, raw sensor stream, events</text>
<line class="d-line" x1="144" y1="64" x2="418" y2="64" marker-end="url(#arrow-channels)"/>
<text class="d-edge" x="281" y="54" text-anchor="middle">a public Bluetooth standard</text>
<line class="d-line" x1="144" y1="168" x2="418" y2="168" marker-end="url(#arrow-channels)"/>
<text class="d-edge" x="281" y="158" text-anchor="middle">specific to WHOOP</text>
</svg>
<figcaption>Two channels leave the strap: one public standard, one specific to WHOOP.</figcaption>
</figure>

## Standard heart-rate channel

This is the same channel a chest strap or a gym machine uses. It is defined by the [Bluetooth Heart Rate Service specification](https://www.bluetooth.com/specifications/specs/heart-rate-service/).

About once per second the strap sends one report. Each report holds:

| Value | What it is | How it is sent |
|---|---|---|
| Heart rate | The current pulse, in beats per minute | One whole number, in every report |
| R-R intervals | The time between one heartbeat and the next, one value for each beat since the last report | Whole numbers counting 1/1024ths of a second. A report holds as many as there were beats, or none |

Battery level travels separately, as one whole number from 0 to 100 percent, defined by the [Battery Service specification](https://www.bluetooth.com/specifications/specs/battery-service/).

### One report, read out

```text
10 73 fd 03
```

| Bytes | Meaning |
|---|---|
| `10` | Flags: R-R intervals follow |
| `73` | Heart rate 115 bpm |
| `fd 03` | One R-R interval: 1021 counts, which is \\( 1021 \times 1000 / 1024 = 997 \\) ms |

A heart rate of 115 bpm means a beat about every 522 ms, so a one-second report normally spans two beats and should carry two intervals. This one carries one.

### What to expect from the R-R intervals

The standard lets a monitor leave intervals out, and the WHOOP 4.0 does so often:

| Condition | Beats in the period | Intervals received |
|---|---|---|
| Moving, 21 s | About 39 | 18, under half |
| At rest, first 30 s after connecting | About 40 | 2 |
| At rest, the next 56 s | About 74 | 59, about 80% |

Some of the intervals that do arrive are wrong: at rest, about half disagree with the heart rate sent in the same report. The byte layout and the full captures are on the [Heart Rate Measurement packet](../protocol/heart-rate-measurement.md) page.

Nothing recorded while the phone was away arrives on this channel. It is live only.

## WHOOP custom channel

Everything else travels here. The rows come from other projects' published notes ([bWanShiTong](https://github.com/bWanShiTong/reverse-engineering-whoop-post), [NOOP](https://github.com/muftiarfan/noop/blob/main/docs/BLE_REVERSE_ENGINEERING.md)).

| Raw value | What it is |
|---|---|
| Stored history records | A timestamped record for each moment the strap was worn, downloaded after the fact |
| Raw sensor stream | The optical and motion signals themselves, at a high rate, on request |
| Events | Things the strap noticed, such as being put on, taken off or charged |
| Clock and status | The strap's own time, battery and version |

A stored history record is reported to hold ([NOOP, protocol notes](https://github.com/muftiarfan/noop/blob/main/docs/PROTOCOL.md)):

| Field | Meaning |
|---|---|
| Timestamp | When the record was taken, by the strap's clock |
| Heart rate | Beats per minute |
| Beat-to-beat intervals | The intervals that fell inside the record |
| Gravity vector | Three numbers giving the wrist's orientation |
| Skin contact | Whether the strap was on the body |
| Red and infrared readings | Raw light values used for blood oxygen |
| Skin temperature | A raw sensor reading, not yet in degrees |
| Respiratory rate | A raw value |
| Signal quality | How trustworthy the optical reading was |

The framing, field offsets and scale factors belong on the [WHOOP 4.0 custom channel](../protocol/whoop4-custom-channel.md) and [History download](../protocol/history.md) pages.

## What never leaves the strap

Sleep stages, strain, recovery and an HRV score are not in either channel. The strap sends measurements. Scores are built from them afterwards, which in Nadi means by formulas written in this book.

## Raw is not the same as true

Every value above is already an estimate made by the strap: a beat it believes it saw, a temperature from a sensor that also feels the air. Nadi records these as they arrive, in the [raw capture](../protocol/capture.md), and treats cleaning as a separate, visible step.

## References

- [Bluetooth SIG, Heart Rate Service](https://www.bluetooth.com/specifications/specs/heart-rate-service/). The standard channel.
- [Bluetooth SIG, Battery Service](https://www.bluetooth.com/specifications/specs/battery-service/). Battery level.
- [bWanShiTong, reverse engineering the WHOOP 4.0](https://github.com/bWanShiTong/reverse-engineering-whoop-post). The custom channel and its commands.
- [NOOP, Bluetooth notes](https://github.com/muftiarfan/noop/blob/main/docs/BLE_REVERSE_ENGINEERING.md) and [protocol notes](https://github.com/muftiarfan/noop/blob/main/docs/PROTOCOL.md). History records, the raw stream and events.

Next: [Reading, not hacking](reading-not-hacking.md).
