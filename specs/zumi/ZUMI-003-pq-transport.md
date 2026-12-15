# ZUMI-003: Post-quantum transport core (Rust, UniFFI)

Status: draft
Milestone: M1
Depends on: ZUMI-002, rust/pq-probe

## Why

P3: the device must offer only post-quantum key exchange and fail if the
server cannot do it. Android's platform TLS (Conscrypt/BoringSSL) gained
hybrid ML-KEM, but apps had to opt in and the offered list is not under our
control on every device and version. The probe already has a rustls provider
whose key exchange list holds exactly one group; ZUMI reuses it.

## Scope

- New crate `rust/zumi-core` in the existing workspace.
- `fetch_inbox(base_url, token, since) -> Result<Inbox, TransportError>`
  over TLS 1.3 with the provider from `fidi-pq-probe` (hybrid
  `X25519MLKEM768` only; pure `MLKEM768` behind a flag for later).
- Kotlin and Swift bindings generated with UniFFI.
- Builds for `aarch64-linux-android`, `armv7-linux-androideabi` (older
  watches) and `x86_64-linux-android` (emulator); Apple targets in ZUMI-008.

## Out of scope

Kotlin networking libraries (OkHttp, Ktor) for anything that leaves the
device. The UI never opens a socket.

## Errors (shown to the user as written)

- `transport refused`: the server did not negotiate a post-quantum group.
- `unreachable`: no connection or timeout.
- `unauthorized`: token rejected.
- `bad response`: anything else.

None of them is ever retried with a weaker configuration.

## Acceptance criteria

- [ ] AC1 Unit test: the provider offers exactly one key exchange group.
- [ ] AC2 Integration tests (local rustls servers, as in pq-probe): hybrid
      server succeeds; classical-only server gives `transport refused`;
      nothing listening gives `unreachable`.
- [ ] AC3 `cargo build --target aarch64-linux-android` in CI with the NDK.
- [ ] AC4 Generated Kotlin bindings compile and a JVM-free smoke test calls
      `fetch_inbox` from an Android instrumentation test on the emulator.
- [ ] AC5 Against Gardisto, the negotiated group is logged as
      `X25519MLKEM768` (nginx `$ssl_curve` in the access log).

## Open questions

- Certificate checking: Mozilla roots (webpki-roots) plus pinning the Let's
  Encrypt intermediate, or roots only.
