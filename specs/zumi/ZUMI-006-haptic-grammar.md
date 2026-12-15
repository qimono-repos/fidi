# ZUMI-006: Haptic grammar

Status: draft
Milestone: M3
Depends on: ZUMI-004 (phone), ZUMI-005 (watch)

## Why

Most apps treat vibration as on or off. ZUMI's promise is that you know how
serious it is before you look. This is the haptic UX milestone.

## The grammar (v1)

| Meaning | Pattern | Intent |
|---|---|---|
| info | one soft tick | "for later" |
| warning | two crisp taps, 120 ms apart | "look when you can" |
| critical | rising buzz, then a heavy thud | "look now" |
| resolved | one falling buzz | "all clear" |
| ZUMADO repeat | the critical pattern every 2 minutes | "still not fixed" |

## Platforms

- Android and Wear OS: `VibrationEffect.Composition` primitives (tick, click,
  thud, quick rise, slow rise, quick fall). Support varies by device: ask the
  hardware (`Vibrator.arePrimitivesSupported`) and map each meaning to the
  best supported pattern, with a waveform equivalent where a primitive is
  missing. (A haptic substitute is not a security fallback; P3 is about
  cryptography.)
- watchOS: the fixed `WKHapticType` set (notification, success, failure,
  retry, ...). The grammar is designed on the overlap of both platforms.

## Acceptance criteria

- [ ] AC1 Blind test: with eyes closed, Albert names the severity of 10
      random patterns on each Galaxy watch, at least 9 correct.
- [ ] AC2 Each pattern is defined once in a table in code and shared by phone
      and watch.
- [ ] AC3 A per-severity "silent" switch exists; critical cannot be silenced
      while ZUMADO is on.

## Open questions

- A quantum toy for the quantum week: feel a qubit measurement (one tick for
  0, two for 1), many shots to feel the probabilities.
