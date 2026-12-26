# The strap

The WHOOP 4.0 is a screenless wrist sensor. It measures, stores what it measures, and sends it over Bluetooth. It shows nothing and scores nothing by itself; every number a wearer sees is computed somewhere else from what the strap sent.

That is why it suits Nadi. The strap is the instrument, and the interpretation is open to be written.

## What it measures

The sensor list comes from [WHOOP's own description of the 4.0](https://www.whoop.com/thelocker/chief-technology-officer-whoop-4-0-accuracy) and an [independent review](https://dcrainmaker.com/2021/11/whoop-platform-review.html), not from anything Nadi has observed.

| Sensor | Measures | Used for |
|---|---|---|
| [Green light and photodiodes](https://en.wikipedia.org/wiki/Photoplethysmography) | Blood volume changes under the skin | Heartbeats, and from them heart rate and beat timing |
| Red and infrared light | Light absorbed at two further wavelengths | [Blood oxygen](https://en.wikipedia.org/wiki/Pulse_oximetry) estimates |
| [Accelerometer](https://en.wikipedia.org/wiki/Accelerometer) | Movement and orientation of the wrist | Activity, sleep detection, rejecting motion noise |
| Skin temperature sensor | Temperature at the wrist | Night-to-night temperature change |
| Skin contact detection | Whether the strap is on a wrist | Discarding readings taken off the body |

## What it does with the measurements

1. **Detects beats itself.** The strap turns the optical signal into heartbeats on board. Over the standard channel it sends the result, not the light signal. See [Sampling](../signal/sampling.md).
2. **Stores readings when no phone is near.** It keeps a history in its own memory and hands it over when a phone connects, according to [NOOP's notes](https://github.com/muftiarfan/noop/blob/main/docs/BLE_REVERSE_ENGINEERING.md).
3. **Sends live values while connected.** About one heart-rate report per second.

## What it does not do

- It has no screen, no buttons for data, and no GPS.
- It does not compute sleep stages, strain or recovery. No such fields appear in the data [other projects have documented](https://github.com/muftiarfan/noop/blob/main/docs/PROTOCOL.md). Those scores are produced from the strap's data after it leaves the strap.

## References

- [WHOOP, on the 4.0's sensors and accuracy](https://www.whoop.com/thelocker/chief-technology-officer-whoop-4-0-accuracy). Five LEDs (three green, one red, one infrared) and four photodiodes.
- [WHOOP, introducing the 4.0](https://www.whoop.com/thelocker/podcast-139-introducing-the-whoop-4-0). Skin temperature and blood oxygen sensing.
- [DC Rainmaker, WHOOP 4.0 review](https://dcrainmaker.com/2021/11/whoop-platform-review.html). Independent account of the same hardware.
- [NOOP, Bluetooth notes](https://github.com/muftiarfan/noop/blob/main/docs/BLE_REVERSE_ENGINEERING.md). On-board storage and what the strap sends.

Next: [What it sends](raw-data.md).
