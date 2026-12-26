# References

Each page lists the sources it draws on. This is the full list.

## Standards

- [Bluetooth SIG, Heart Rate Service 1.0](https://www.bluetooth.com/specifications/specs/heart-rate-service/) ([full text](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/HRS_v1.0/out/en/index-en.html)). Source of the `0x2A37` packet layout.
- [Bluetooth SIG, Battery Service](https://www.bluetooth.com/specifications/specs/battery-service/). Source of `0x2A19`.
- [Task Force of the European Society of Cardiology and the North American Society of Pacing and Electrophysiology (1996), *Heart rate variability: standards of measurement, physiological interpretation, and clinical use*](https://doi.org/10.1161/01.CIR.93.5.1043). Source of the RMSSD and SDNN definitions.

## The strap

- [WHOOP, on the 4.0's sensors and accuracy](https://www.whoop.com/thelocker/chief-technology-officer-whoop-4-0-accuracy).
- [WHOOP, introducing the 4.0](https://www.whoop.com/thelocker/podcast-139-introducing-the-whoop-4-0).
- [DC Rainmaker, WHOOP 4.0 review](https://dcrainmaker.com/2021/11/whoop-platform-review.html).

## Other projects

What this book says about the custom channel comes from these. Nadi copies no code from them.

- [bWanShiTong, *Reverse Engineering Whoop 4.0 for fun and FREEDOM*](https://github.com/bWanShiTong/reverse-engineering-whoop-post). Packet-capture method, custom service and characteristic names.
- NOOP: [Bluetooth notes](https://github.com/muftiarfan/noop/blob/main/docs/BLE_REVERSE_ENGINEERING.md), [protocol notes](https://github.com/muftiarfan/noop/blob/main/docs/PROTOCOL.md) and [analytics notes](https://github.com/muftiarfan/noop/blob/main/docs/ANALYTICS.md). Sensor rates, service layout, record fields, and the starting values for smoothing and HRV cleaning constants.
- [OpenStrap Edge](https://github.com/OpenStrap/edge), and [issue 673](https://github.com/OpenStrap/edge/issues/673) on firmware that requires a WHOOP-issued credential.

## Background

- [Georgios Konstantopoulos, the essay on solid and liquid layers](https://www.paradigm.xyz/writing/liquid-software).
