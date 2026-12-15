# ZUMI-008: iPhone and Apple Watch

Status: draft
Milestone: M4
Depends on: ZUMI-003, ZUMI-006, D-ZUMI-2

## Why

Same name, same mascot, same transport on the second platform. Apple Watch
apps ship inside an iPhone app.

## Scope

- `apple/`: Xcode project, SwiftUI iPhone app and watchOS app.
- `zumi-core` built for Apple targets; UniFFI Swift bindings.
- Polling with background app refresh (iOS decides the timing; document the
  real interval measured on the iPhone).
- Haptics with `WKHapticType` per ZUMI-006.
- Developed on the Mac mini (watchOS simulator) and the physical Apple Watch.

## Acceptance criteria

- [ ] AC1 Same `transport refused` behaviour as Android against a classical
      server.
- [ ] AC2 A firing alert reaches the Apple Watch as one notification.
- [ ] AC3 ZUMADO on watchOS: decide whether iOS background limits allow the
      2-minute cycle; if not, document the closest honest behaviour.

## Open questions

- watchOS background limits for ZUMADO.
