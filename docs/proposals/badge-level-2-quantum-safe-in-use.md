# Proposal: badge level 2, quantum-safe in use

Status: proposed (2026-12-09).

## The idea

Level 1 protects the **delivery** of software (a quantum computer cannot forge
a release). Level 2 would protect what the software **does**: a package at
level 2 does not expose its users' data to a quantum attacker at runtime.

The threat is "harvest now, decrypt later": traffic encrypted today with a
classical key exchange (X25519, ECDH, RSA) can be recorded now and decrypted
once a large enough quantum computer exists. Signatures only need to be
quantum-safe when the attacker has the quantum computer; key exchange needs to
be quantum-safe **today**, because the recording happens today.

## Criteria (draft)

1. A crypto inventory (CycloneDX 1.6 CBOM) of what the package ships and
   configures: TLS configs, SSH configs, keys, certificates, crypto calls in code.
2. No **key exchange** protecting long-lived data uses a classical-only group:
   TLS must offer `X25519MLKEM768` (or another ML-KEM hybrid), SSH must offer
   `mlkem768x25519-sha256` (or `sntrup761x25519-sha512`).
3. Authentication may stay classical for now (see "state of the world"), but
   must be listed in the inventory with a migration note.
4. Packages with no cryptography at all (ARANGXU today) pass trivially, and the
   report says so.

## State of the world (checked 2026-12-09)

- **TLS key exchange is ready.** OpenSSL 3.5 (April 2025) ships ML-KEM and
  the `X25519MLKEM768` hybrid. nginx gets it by being built against OpenSSL
  3.5 or later; leaving `ssl_ecdh_curve` unset uses OpenSSL's default list, or
  set `ssl_ecdh_curve X25519MLKEM768:X25519;`. A common trap: old hardening
  guides set `ssl_ecdh_curve X25519:secp384r1:prime256v1;`, which silently
  removes the hybrid. Ubuntu 24.04 ships OpenSSL 3.0 (no ML-KEM); Debian 13
  and Ubuntu 26.04 ship 3.5. Sources: https://blog.nginx.org/blog/pqc-nginx ,
  https://gixy.getpagespeed.com/checks/ssl-ecdh-curve/
- **SSH key exchange is ready.** OpenSSH has had a post-quantum default since
  9.0 (2022); `mlkem768x25519-sha256` became the default in 10.0 (April 2025)
  and 10.1 warns when a connection is not post-quantum.
  Source: https://www.openssh.org/pq.html
- **Clients are mostly ready.** Cloudflare reported in 2026 that a majority of
  human-initiated HTTPS traffic to its network uses post-quantum key agreement.
  Source: https://radar.cloudflare.com/post-quantum
- **Web certificates are not ready.** Browsers still authenticate servers with
  classical certificates. Chrome has said it has no immediate plan to add
  X.509 certificates with post-quantum keys to its root store and is building
  Merkle Tree Certificates in the IETF PLANTS working group instead.
  Source: https://security.googleblog.com/2026/02/cultivating-robust-and-efficient.html
  This is why criterion 3 lets authentication stay classical for now.

## Qimono (TM) examples

| Asset | Today (to be checked) | Level 2 action |
|---|---|---|
| qimono.online web (nginx, browser IDE) | depends on the VPS OpenSSL version | OpenSSL 3.5+, `X25519MLKEM768` first, verify with `openssl s_client -groups X25519MLKEM768` and the `$ssl_curve` log variable |
| VPS SSH | depends on the OpenSSH version | OpenSSH 10+, confirm `mlkem768x25519-sha256` in `ssh -Q kex` and in the server's `KexAlgorithms` |
| ARANGXU | no network, no crypto | passes trivially |

## Open questions

- Which inventory tool: write `fidi inventory` in Guile (ARANGXU SPEC 7.2
  describes the scanner), or reuse an existing CBOM tool?
- Does level 2 apply to the packages only, or also to the Qimono (TM) services
  that distribute them (qimono.online)?
