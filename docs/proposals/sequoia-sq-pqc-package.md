# Spec draft: `sequoia-sq-pqc`

Status: accepted as P1 work; this is the draft spec (2026-12-09).

## Why

Guix's `sequoia-sq` is built with the Nettle backend. Sequoia's post-quantum
support (ML-DSA, ML-KEM) is only in the OpenSSL backend, starting with
sequoia-openpgp 2.2.0-pqc.1 and sq 1.4.0-pqc.1 (Sequoia blog, 2025-11-15:
https://sequoia-pgp.org/blog/2025/11/15/202511-post-quantum-cryptography/).
Without a post-quantum capable `sq`, every `pqc-verified-origin` fails, which
is correct but means no package can reach badge level 1.

## Package

- Name `sequoia-sq-pqc`, module `(fidi packages sequoia)`.
- Source: the sq release with post-quantum support (1.4.0 or later), Cargo
  feature `crypto-openssl` instead of `crypto-nettle`.
- Input: OpenSSL 3.5 or later. Checked on the VPS on 2026-12-09 with Guix
  commit 28f81558522962614fdb46f8e6baa3d7f0c36340: Guix ships `openssl` 3.5.7
  (`gnu/packages/tls.scm`), so no OpenSSL package is needed in the channel.
  Use that variable explicitly so an older OpenSSL can never be picked (fail
  fast).
- Rust dependencies: generate the crate inputs with Guix's crate importer
  from sq's `Cargo.lock` (`guix import crate --lockfile=...`), the current
  Guix practice for Rust applications.
- Tests: sq's own test suite, plus a channel test that verifies a known
  ML-DSA-65+Ed25519 signature fixture and rejects a tampered file.

## Done when

- `guix build sequoia-sq-pqc` succeeds and `sq version` reports the OpenSSL backend.
- `pqc-verified-origin` defaults to it.
- The tamper test in `docs/release.md` step 9 fails as expected.

## Unknowns

- Exact sq release and Cargo feature names at implementation time (check
  sq's `Cargo.toml` and NEWS).
- Build time and closure size of the Rust dependency graph in Guix.
