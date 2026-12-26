# Liquid fitness tracking

A fitness tracker is two things: a sensor you wear and an app you cannot change.

The sensor is good. It measures your heartbeat, your movement and your skin temperature all day. The app decides everything else: which metrics exist, how they are scored, what the screen shows and what you are allowed to ask. When you want something it does not offer, you wait or go without.

Nadi is an attempt to make the app as personal as the body it measures.

## The idea

An [essay by Georgios Konstantopoulos](https://www.paradigm.xyz/writing/liquid-software) argues that once writing code is nearly free, the real engineering decision is what stays solid and what stays liquid. A small, trusted core holds firm. Everything above it can be rewritten, by you or by an agent, as often as you like.

Nadi applies that split to a fitness tracker.

## What stays solid

These parts change rarely, are tested hard and are the same for everyone.

- **The signal.** Turning the strap's bytes into heart rate, beat timing and motion. Every decoder is checked against frames captured from real hardware.
- **The perimeter.** Nadi reads from the strap. Commands that can erase, reboot or reflash a strap are not in the codebase. Your data stays on your device.
- **The record.** Raw samples are stored as they arrived, so any metric can be recomputed later from the original signal.
- **The design system.** One set of colours, type and components, so a screen written today still looks like Nadi.

## What stays liquid

These parts are yours to reshape.

- **Metrics.** Your own recovery formula, your own definition of strain, a sleep score that weighs what matters to you.
- **Screens.** A dashboard for race week, another for a deload, another for when you are ill.
- **Experiments.** Cross-check two devices. Test whether late meals move your resting heart rate. Ask a question nobody built a feature for.

A liquid change is written against the solid core and replayed over your recorded data before it replaces what was there. If it disagrees with the past in a way you did not intend, it does not ship.

## Principles

1. **Raw first.** Keep the signal; derive everything else.
2. **Read-only by default.** Nadi listens to the strap. It does not reconfigure it.
3. **Every score shows its working.** No number without the formula behind it.
4. **New metrics replay on old data.** History is the test suite.
5. **Yours to change.** If you can describe it, you should be able to have it.

## What Nadi is not

- Not a way around a subscription. Keep yours if it serves you. Nadi exists because a fixed app limits what you can do with your own data.
- Not a medical device. Every derived number is an estimate.
- Not affiliated with WHOOP, Paradigm or any device maker.

## Where it stands

Today Nadi works with one strap, the WHOOP 4.0. The solid core reads live heart rate and beat timing and computes heart rate variability. The liquid layer described above is the direction, not yet the product. See the [README](README.md) for current status.
