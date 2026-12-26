# Reading, not hacking

Nadi reads measurements from a strap its user owns. It does not break into anything. This page states exactly where that line is, so the project stays on the right side of it as it grows.

## What Nadi does

- **Listens to a device you own.** The strap is on your wrist and the data is about your body.
- **Uses the strap's own Bluetooth interface.** The strap offers its data to a connected phone. Nadi connects as a phone and reads what is offered.
- **Uses a public standard today.** Everything Nadi currently reads comes over the standard Bluetooth heart-rate channel, the one every heart-rate monitor implements.
- **Computes its own numbers.** Every metric comes from a formula in this book, applied to data stored on your phone.

## What Nadi never does

| Never | Why it matters |
|---|---|
| Touch WHOOP's servers, accounts or app | Nadi has no login, calls no WHOOP service and reads nothing from the official app |
| Unlock or imitate paid features | Nadi shows its own estimates from its own formulas. It does not reproduce WHOOP's scores or claim to |
| Modify the strap | No firmware changes, no settings rewritten, nothing left different after a session |
| Send destructive commands | Erasing, rebooting and reflashing are never sent |
| Defeat a protection | If the strap refuses to hand something over, Nadi does not get it. It does not break encryption or forge credentials |
| Reach a strap that is not yours | Nadi talks only to the strap its user chooses to connect |

## The custom channel

Reading stored history will need WHOOP's own channel, which WHOOP has not documented. What is known about it comes from people observing the traffic of straps they own and publishing what they saw (see [References](../references.md)).

Nadi's rules for that work:

- Learn the format by observing a strap the developer owns, and record what was observed, with the date and the amount of data behind it.
- Send only the requests needed to read: the strap's clock, its status and its stored records.
- Copy no code from WHOOP, and none from other projects.
- Stop at any protection. Newer straps are [reported to require a credential issued by WHOOP](https://github.com/OpenStrap/edge/issues/673); where that is so, Nadi does not support them.

## Why build it at all

The aim is not to avoid paying for anything. It is to be able to change the software: add a metric, see the formula behind a score, rerun a new idea over old data. A sealed app cannot offer that, however good it is.

## References

- [Bluetooth SIG, Heart Rate Service](https://www.bluetooth.com/specifications/specs/heart-rate-service/). The public standard Nadi reads today.
- [bWanShiTong, reverse engineering the WHOOP 4.0](https://github.com/bWanShiTong/reverse-engineering-whoop-post) and [NOOP, Bluetooth notes](https://github.com/muftiarfan/noop/blob/main/docs/BLE_REVERSE_ENGINEERING.md). Published observations of the custom channel.
- [OpenStrap Edge, issue 673](https://github.com/OpenStrap/edge/issues/673). The report that newer firmware requires a WHOOP-issued credential.

## What this page is not

This is a statement of what the project does and refuses to do. It is not legal advice, and it makes no claim about WHOOP's terms of use. Nadi is not affiliated with or endorsed by WHOOP, and using it alongside or instead of the official app is the user's own decision.
