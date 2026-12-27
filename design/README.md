# Design boards

Mock-ups of Nadi's screens, drawn before each screen was built. They are
references, not the source of truth: the app itself is the SwiftUI code in
`swift/Nadi/`, and the two can drift.

- `boards/` holds one standalone HTML page per screen, 390 × 844, with made-up
  data. Open any of them in a browser. `canvas.json` lays them out side by side
  on a design canvas.
- `generate.py` writes every board. Change the script and run it again; do not
  edit the boards by hand.

```bash
python3 design/generate.py
```

| Board | Screen |
|---|---|
| `Dashboard` | Home, with the day's activities |
| `HomeEmpty` | Home, nothing recorded today |
| `HomePast` | Home, an earlier day |
| `Picker` | Start, choosing an activity |
| `Activity` | An activity being recorded |
| `Zones` | Activity detail, with time in each zone |
| `Profile` | Profile |
| `Strap` | Strap |
| `StrapDiag` | Strap, with Diagnostics open |
| `States` | The status pill in each of its states |
