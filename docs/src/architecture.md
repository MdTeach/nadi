# Data path

Nadi has two parts. A thin shell talks to the strap and draws the screen. A core gives every byte its meaning and holds every formula.

<figure class="diagram">
<svg viewBox="0 0 800 316" role="img" aria-label="The strap sends packets over Bluetooth to the link, which passes raw bytes with their arrival time to the core and writes every packet to a capture file. The core sends a snapshot to the screen.">
<defs><marker id="arrow-path" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto-start-reverse"><path class="d-head" d="M0 0 L10 5 L0 10 z"/></marker></defs>
<rect class="d-group" x="178" y="24" width="606" height="276" rx="10"/>
<text class="d-group-label" x="196" y="50">Nadi on the phone</text>
<rect class="d-box" x="16" y="96" width="112" height="68" rx="8"/>
<text class="d-title" x="72" y="127" text-anchor="middle">Strap</text>
<text class="d-sub" x="72" y="146" text-anchor="middle">WHOOP 4.0</text>
<rect class="d-box" x="204" y="96" width="140" height="68" rx="8"/>
<text class="d-title" x="274" y="127" text-anchor="middle">Bluetooth link</text>
<text class="d-sub" x="274" y="146" text-anchor="middle">receives packets</text>
<rect class="d-box d-box-strong" x="450" y="96" width="132" height="68" rx="8"/>
<text class="d-title" x="516" y="127" text-anchor="middle">Core</text>
<text class="d-sub" x="516" y="146" text-anchor="middle">decodes, computes</text>
<rect class="d-box" x="652" y="96" width="116" height="68" rx="8"/>
<text class="d-title" x="710" y="127" text-anchor="middle">Screen</text>
<text class="d-sub" x="710" y="146" text-anchor="middle">draws it</text>
<path class="d-box" d="M204 212 h140 v62 q-35 14 -70 0 t-70 0 z"/>
<text class="d-title" x="274" y="238" text-anchor="middle">Capture file</text>
<text class="d-sub" x="274" y="257" text-anchor="middle">the raw record</text>
<line class="d-line" x1="128" y1="130" x2="202" y2="130" marker-end="url(#arrow-path)"/>
<text class="d-edge" x="153" y="121" text-anchor="middle">BLE</text>
<line class="d-line" x1="344" y1="130" x2="448" y2="130" marker-end="url(#arrow-path)"/>
<text class="d-edge" x="396" y="121" text-anchor="middle">raw bytes</text>
<text class="d-edge" x="396" y="149" text-anchor="middle">+ arrival time</text>
<line class="d-line" x1="582" y1="130" x2="650" y2="130" marker-end="url(#arrow-path)"/>
<text class="d-edge" x="616" y="121" text-anchor="middle">snapshot</text>
<line class="d-line" x1="274" y1="164" x2="274" y2="210" marker-end="url(#arrow-path)"/>
<text class="d-edge" x="286" y="192">every packet</text>
</svg>
<figcaption>Bytes are decoded in exactly one place, the core. Everything before it only carries them.</figcaption>
</figure>

## Parts

| Part | Responsibility |
|---|---|
| Bluetooth link | Scanning, connecting and subscribing. Receives packets and stamps each with the phone's clock. |
| Capture file | Every packet, exactly as it arrived. See [Raw capture](protocol/capture.md). |
| Core | Packet decoding, heart-rate smoothing, HRV. Touches no radio, file or screen. |
| Screen | Draws what the core reports. |

## The boundary

The shell never interprets a packet. It hands each one to the core unchanged, together with its arrival time.

The core answers with a snapshot:

| Field | Meaning |
|---|---|
| Heart rate | Smoothed value in bpm. See [Heart rate](metrics/heart-rate.md). |
| HRV | Present once enough clean beats have arrived. See [Heart rate variability](metrics/hrv.md). |

Bytes that are not a valid packet produce no snapshot.

The core keeps one session of state per connection. A new session starts on every disconnect, so readings from one connection never leak into the next.

## Why this split

- The core can be exercised on a computer with recorded packets, with no phone or strap.
- The same core can replay old captures through a new formula, and cross-check against another device's export.
- Only the shell depends on the phone's operating system.

## Not built yet

- **Storage.** Raw packets are written to a [capture file](protocol/capture.md) per connection. There is no database, and derived values are not stored.
- **A state machine for the connection.** Scan, connect and subscribe are handled as they happen today. The custom channel needs strict ordering and will need one.
