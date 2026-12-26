# WHOOP 4.0 custom channel

> **Stub.** Not implemented yet.

The standard heart-rate service carries only live heart rate and R-R intervals. Everything else the strap records travels over a vendor-specific service, `61080001-8d6d-82b8-614a-1c8cb0f8dcc6`, described by [bWanShiTong](https://github.com/bWanShiTong/reverse-engineering-whoop-post) and [NOOP](https://github.com/muftiarfan/noop/blob/main/docs/BLE_REVERSE_ENGINEERING.md).

This page will specify:

- The service's characteristics and which direction each carries data.
- Pairing: what triggers it and what the strap withholds until it happens.
- The frame envelope: start byte, length, header checksum, type, sequence, command, payload and payload checksum.
- The checksum algorithms and their parameters.
- Reassembly of frames split across notifications.
- The connect handshake and its ordering constraints.
- The command set Nadi sends, and the destructive commands it never will.
- Packet types and event numbers.
