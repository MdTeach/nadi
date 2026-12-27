# Nadi brand notes

## Name

**Nadi** (नाडी, *nāḍī*) is the Nepali and Sanskrit word for pulse. Its near-twin नदी (*nadī*) means river. The brand sits on both: a pulse that flows.

Write it **Nadi** in prose and **nadi** in the wordmark, repo name and bundle identifier.

## Tagline

**Liquid fitness tracking.**

Longer form, for the repo description and store listing:

> A fitness tracker app you can reshape. A small, tested core reads your strap; the metrics and screens above it are yours to rewrite.

## Voice

- Plain and specific. Say what a number is and how it was computed.
- Honest about limits. Estimates are called estimates.
- No hype, no guilt. Nadi does not tell anyone they slept badly in capital letters.
- Never describe Nadi as a way to avoid paying for something.

## The two materials

The identity follows the product's split.

| Material | Stands for | Use it for |
|---|---|---|
| **Solid** | The tested core, the raw record | The disc in the mark, backgrounds, frames, body text |
| **Liquid** | Metrics and screens you can change | The flow lines in the mark, charts, live values |

## Colour

The identity is one colour on one ground. No gradients, no second brand colour. The app has two exceptions, listed under [Inside the app](#inside-the-app).

| Token | Hex | Role |
|---|---|---|
| Ink | `#111418` | The mark and text on light; background on dark |
| Paper | `#F6F4EF` | Background on light; the mark and text on dark |
| Water | `#1F7A8C` | Inside the app only: chart lines and live values on Paper |
| Water on Ink | `#4FB3C8` | The same role on the dark live screen, where Water is too dim for a thin line |

Never signal state with colour alone; pair it with a label or shape.

### Inside the app

- **Ground.** Every screen sits on one dark ground: Ink shading to near-black, with a soft Water glow at the top left and two much fainter glows (green, amber) at the right edge and the bottom. It is the only gradient in the product.
- **Heart rate zones.** Six colours, rest to zone 5: `#737B84`, `#B5C9D8`, `#3F9BD0`, `#46B894`, `#F8A65A`, `#F7631B`. They follow the palette WHOOP uses, so the zones read the same in both apps. Use them only for zones, and always next to the zone's name.

## Type

- **Wordmark:** lowercase, medium weight, widely spaced. Set in Avenir Next for now.
- **Interface:** the system font (SF Pro on iOS).
- **Numbers:** SF Pro Rounded with tabular figures, so live values do not jitter.
- **Code and raw data:** SF Mono.

## Mark

A stream parting around a stone. The disc is the solid core; the lines are everything that flows around it. The curves are the streamlines of water passing a cylinder, computed in [`scripts/logo.py`](scripts/logo.py), so the mark can be regenerated exactly.

- [`docs/assets/mark-fine.svg`](docs/assets/mark-fine.svg): sixteen fine lines, for large sizes and print.
- [`docs/assets/mark.svg`](docs/assets/mark.svg): eight bold lines on Ink, for avatars and small sizes.
- [`docs/assets/app-icon.svg`](docs/assets/app-icon.svg): the bold mark without rounded corners, the source of the iOS app icon.
- [`docs/assets/banner.svg`](docs/assets/banner.svg): fine mark with wordmark and tagline, for the README and social preview.

Keep it monochrome and flat. Do not tilt it, colour the disc, or add a heartbeat line.

## GitHub

- **Repository:** `nadi`
- **Description:** Liquid fitness tracking. A fitness tracker app you can reshape, with a Rust core and a native iOS app. WHOOP 4.0 only for now.
- **Topics:** `fitness-tracker`, `heart-rate`, `hrv`, `bluetooth-le`, `rust`, `swift`, `swiftui`, `uniffi`, `ios`, `local-first`
