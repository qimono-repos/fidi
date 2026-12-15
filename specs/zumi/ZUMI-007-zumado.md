# ZUMI-007: ZUMADO, emergency mode

Status: draft
Milestone: M3 (a feature: may move in Linear without blocking others)
Depends on: ZUMI-004, ZUMI-005, ZUMI-006

## Why

Some situations need more than one buzz every 15 minutes, for example the UPS
on battery. ZUMADO is a flag on the watch: off by default; on, it checks and
buzzes every 2 minutes for 30 minutes, then switches itself off.

## Design

- Android cannot run periodic background work more often than every 15
  minutes, and Doze throttles alarms. ZUMADO therefore runs as a **time-boxed
  foreground service** on the phone (type `dataSync`), with its own permanent
  notification "ZUMADO on, until HH:MM" and an "Off" action.
- Every 2 minutes: poll the mailbox (ZUMI-003), play the critical pattern
  (ZUMI-006) while any critical alert is firing.
- Hard stop after 30 minutes, always. A forgotten ZUMADO can never drain the
  battery overnight.
- Turned on by hand (watch or phone). The mailbox may suggest it
  (`zumado_suggested`, ZUMI-002); the app asks, it never turns itself on.

## Acceptance criteria

- [ ] AC1 Toggled on, the service starts and its notification shows the end
      time.
- [ ] AC2 Over 30 minutes the mailbox is polled 15 times (plus or minus 1).
- [ ] AC3 At 30 minutes the service stops and ZUMADO reads "off" on phone and
      watch.
- [ ] AC4 Turning it off stops polling within 5 seconds.
- [ ] AC5 With no critical alert firing, ZUMADO polls but stays silent.
