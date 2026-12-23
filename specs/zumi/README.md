# ZUMI: alerts you can feel

![ZUMI, alerts you can feel. By Qimono (TM)](../../zumi/assets/compositions/zumi-poster.jpg)

ZUMI is a suite member of FIDI by Qimono (TM). Its name is the Esperanto verb
**zumi**, "to buzz": an infinitive like **fidi**, "to trust". FIDI keeps
watch; ZUMI tells you, on your wrist.

**Product truth:** ZUMI watches Qimono (TM) systems for you and taps your
wrist when something needs you. In emergency mode it keeps tapping.

**Mascot:** the hummingbird (*kolibro* in Esperanto, *picaflor* in Argentina).
It is named for the buzz of its wings, it is the smallest bird (it fits a watch
face), it hovers still while watching and darts when it acts, and it defends
its territory against much bigger birds. Sibling of FIDI's secretary bird. The
bird remains a bird: no gadgets, no cartoon props.

**Emergency mode:** **ZUMADO**, Esperanto for continuous buzzing (the suffix
`-ad-` marks a continuing action).

## The chain

```
Prometheus (HQ) -> Alertmanager (HQ) -> webhook over the PQ tunnel
  -> mailbox on Gardisto (behind PQ-only nginx)
  <- ZUMI on phone and watch polls the mailbox (Rust core, ML-KEM only)
  -> notification + haptic pattern on the wrist
```

## Milestones

| Milestone | Outcome | Specs |
|---|---|---|
| M0 | Alerts leave Prometheus and wait in the Gardisto mailbox | ZUMI-001, ZUMI-002 |
| M1 | Rust post-quantum core callable from Kotlin, fails fast | ZUMI-003 |
| M2 | ClojureDart proven on the physical watch; Android phone app | ZUMI-011, ZUMI-004 |
| M3 | Wear OS module and the haptic grammar | ZUMI-005, ZUMI-006, ZUMI-007 |
| M4 | Apple (iPhone and watchOS), distribution, branding | ZUMI-008, ZUMI-009, ZUMI-010 |

ZUMADO (ZUMI-007) is a feature, not a foundation: if it causes extra
difficulty, it moves in Linear without touching the other specs.

## Specs

- [ZUMI-001](ZUMI-001-alert-pipeline.md) Alert pipeline: Alertmanager and webhook
- [ZUMI-002](ZUMI-002-mailbox-api.md) Mailbox API on Gardisto
- [ZUMI-003](ZUMI-003-pq-transport.md) Post-quantum transport core (Rust, UniFFI)
- [ZUMI-004](ZUMI-004-android-phone.md) Android phone app
- [ZUMI-005](ZUMI-005-wear-os.md) Wear OS module (Galaxy Watch 5, 6)
- [ZUMI-006](ZUMI-006-haptic-grammar.md) Haptic grammar
- [ZUMI-007](ZUMI-007-zumado.md) ZUMADO, emergency mode
- [ZUMI-008](ZUMI-008-apple.md) iPhone and Apple Watch
- [ZUMI-009](ZUMI-009-distribution.md) Distribution: F-Droid and TestFlight
- [ZUMI-010](ZUMI-010-branding.md) Name, mascot and artwork
- [ZUMI-011](ZUMI-011-spike-watch.md) Spike: ClojureDart on a physical Galaxy Watch 5

## Decisions needed before M2 (blocking code, not specs)

- **D-ZUMI-1, Gradle in FIDI: decided 2026-12-15 (QIM-19).** The
  `AGENTS.md` rule was clarified, not changed: it always protected what the
  Guix channel ships. `android/` is outside the channel and ships through
  F-Droid.
- **D-ZUMI-2, language: decided 2026-12-15 (QIM-20, FUNDAMENTO PR #1).**
  ClojureDart on Flutter, Kotlin only inside plugins; to be confirmed by
  ZUMI-011 on the physical watch.

## Devices at HQ

Galaxy Watch 6, Galaxy Watch 5 (two, one with the small screen: the UI
stress test), a Pixel, an iPhone, an Apple Watch and the watchOS simulator on
the Mac mini.
