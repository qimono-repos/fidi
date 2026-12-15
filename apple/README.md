# apple/: ZUMI for iPhone and Apple Watch

Swift because the platform mandates it (watchOS apps ship inside an iPhone
app; FUNDAMENTO P1, exception proposed as D-ZUMI-2).

Placeholder until milestone M4 ([ZUMI-008](../specs/zumi/ZUMI-008-apple.md)).
Planned: an Xcode project with a SwiftUI iPhone app and a watchOS app, using
the same `rust/zumi-core` through UniFFI Swift bindings. Developed on the Mac
mini (watchOS simulator) and tested on the physical Apple Watch. Beta through
TestFlight (needs the Apple Developer Program membership).
