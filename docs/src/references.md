# References

## Standards

- Bluetooth SIG, *Heart Rate Service* and *Heart Rate Profile* specifications. Source of the `0x2A37` packet layout.
- Bluetooth SIG, *Battery Service* specification. Source of `0x2A19`.
- Task Force of the European Society of Cardiology and the North American Society of Pacing and Electrophysiology (1996), *Heart rate variability: standards of measurement, physiological interpretation, and clinical use*. Source of the RMSSD and SDNN definitions.

## Other projects

Facts tagged **Reported** come from these. Nadi copies no code from them.

- [bWanShiTong, *Reverse Engineering Whoop 4.0 for fun and FREEDOM*](https://github.com/bWanShiTong/reverse-engineering-whoop-post). Packet-capture method, custom service and characteristic names.
- [NOOP](https://github.com/muftiarfan/noop), in particular `docs/BLE_REVERSE_ENGINEERING.md` and `docs/ANALYTICS.md`. Sensor rates, service layout, and the starting values for smoothing and HRV cleaning constants.
- [OpenStrap Edge](https://github.com/OpenStrap/edge). Firmware compatibility reports for newer straps.

## Background

- [Georgios Konstantopoulos, the essay on solid and liquid layers](https://www.paradigm.xyz/writing/liquid-software).
