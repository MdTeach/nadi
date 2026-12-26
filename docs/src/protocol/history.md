# History download

> **Stub.** Not implemented. Nothing on this page is verified by Nadi yet.

The strap stores readings in its own memory while no phone is connected. This page will specify how Nadi downloads them.

To cover:

- The stored record layout, per record version, field by field.
- The download sequence and its chunk markers.
- Acknowledgement: when the strap is allowed to forget a chunk, and why Nadi must persist before acknowledging.
- Resuming an interrupted download.
- How stored timestamps relate to the phone's clock.
