# FIDI plan: decisions and phases

Agreed between Albert Gruning and Claude on 2026-12-09 (Paramaribo, UTC-3).
Ideas that are not decided yet live in `proposals/`.

## Decisions

| # | Decision | Why |
|---|---|---|
| D1 | FIDI is the suite; ARANGXU is a member in `arangxu/` | one product family, one channel |
| D2 | Monorepo on `trunk`, plain subfolder (no git subtree) | ARANGXU was never published; history kept in the `arangxu-m1.bundle` archive (M0 8bbaf7b, M1 f0a6fe4) |
| D3 | FIDI's own code is Guile; the Kotlin MCP server is removed | Guix cannot build modern Kotlin or Gradle from source; a Guile MCP server builds with the channel |
| D4 | ARANGXU's numerical engine stays Python for now | NumPy and SciPy are built from source by Guix; see `proposals/language-rule.md` for the open discussion |
| D5 | Guix packages build from signed release tarballs | channel commit authentication is classical; tarball plus ML-DSA signature keeps the guarantee post-quantum |
| D6 | Badge level 1 only for now; level 2 and the quantum-capable label are proposals | ship one claim we can prove |
| D7 | Licence AGPL-3.0-or-later for the whole repository | `licensing.md` |
| D8 | qimono.online hosts the channel, keyring and fingerprint page; qimono.vip stays for end users | services vs landing pages |
| D9 | Release secret key on an encrypted SD card, used only in the offline Guix lobby | `key-policy.md` |
| D10 | kvantpreta repository archived | duplicate of FIDI |
| D11 | The Q-day game is the design basis: a quantum computer exists today and everything harvestable is harvested | `threat-model-qday.md`; strong Ed25519 alone is worth nothing |
| D12 | Fail fast, never fall back: no classical algorithm is offered or accepted as a fallback | a client or build that cannot do post-quantum stops |
| D13 | Channel and Guix revision attestations are required for level 1 (no longer a proposal) | channel and Guix commits are classically signed |
| D14 | Trust checks build with `--no-substitutes` | substitutes skip the verification and are classically signed |
| D15 | The language rule is a Qimono (TM) policy, not a FIDI rule | it lives with Qimono (TM) policies (`proposals/language-rule.md` points there) |
| D16 | On Windows, development runs in Arch Linux on WSL2 with the same Nix flake as the Mac (Guix next to it); the native Windows toolchain (`android/windows-native/`) stays in the repo as a maintained fallback (decided 2026-12-18) | one pinned toolchain on every machine; the fallback covers machines where WSL2 is not possible (`wsl-arch-setup.md`, `windows-zumi-setup.md`) |
| D17 | `docs/journal/` is a folder of session logs: one file per session, named by its start time (`YYYY-MM-DDTHHMM-topic.md`), written once, ending with the HANDOFF block (decided 2026-12-19) | handoffs between machines and agents outlive the chat; one file per session never conflicts across branches (`journal/README.md`) |

## Phases

| Phase | Goal | Done when |
|---|---|---|
| P0 | Monorepo, Guile runtime, real `pqc-verified-origin`, docs | this commit |
| P1 | Trust foundation | `sequoia-sq-pqc` (OpenSSL 3.5.7 from Guix) verifies an ML-DSA signature; key ceremony done in the lobby; certificate embedded and fingerprint on paper; Guix revision pinned and attested; channel attestation format implemented and checked by `fidi check`; tamper test fails as it should |
| P2 | ARANGXU built by Guix | `python-arangxu` builds from a signed tarball with Guix NumPy/SciPy and its tests pass in the check phase |
| P3 | First signed releases | `fidi-v0.1.0` and `arangxu-v0.1.0` on GitHub Releases; `fidi check` says level 1 |
| P4 | MCP polish | MCP Inspector and Claude Code verified; upstream ML-DSA work for Guix proposed |
| P5 | ARANGXU M2 | fleet routing with QAOA (`arangxu/specs/m2-fleet-routing.md`) |

## What changed for ARANGXU

- `arangxu/SPEC.md` sections 7 (quantum-safe layer) and 8 (packaging) are
  superseded by FIDI: signing and verification live here, Guix comes first,
  Debian and Arch packaging are deferred.
- ARANGXU's planned Python MCP server (its M3) is replaced by FIDI's Guile MCP
  server, which calls `arangxu ... --json`.
