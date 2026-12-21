# How to package a post-quantum `sq` for the FIDI channel

A walkthrough, written to teach as well as to do (2026-12-09, Paramaribo
UTC-3). Spec: `proposals/sequoia-sq-pqc-package.md`. Run it on the VPS (it has
Guix) or in the lobby.

## 0. The idea in one paragraph

Guix already has a package `sequoia-sq`, built with the **Nettle** crypto
backend. Sequoia's post-quantum algorithms (ML-DSA, ML-KEM) exist only in its
**OpenSSL** backend, from sq 1.4.0 (pqc releases) on, and need OpenSSL 3.5 or
newer. Guix ships OpenSSL 3.5.7 (checked on the VPS). So the job is: take
Guix's recipe, change the version and the backend, prove it can verify ML-DSA,
and publish it in our channel as `sequoia-sq-pqc`.

## 1. Read the existing recipe

```sh
guix show sequoia-sq          # version, inputs, where it is defined
guix edit sequoia-sq          # opens gnu/packages/sequoia.scm at the definition
```

What to look for in the definition:

- `(build-system cargo-build-system)`: Rust packages are built with Cargo inside the Guix sandbox (no network).
- the source `origin`: URL plus `sha256` of the crate or tarball.
- how the backend is chosen: Cargo **features** (look for `crypto-nettle` and
  `--no-default-features` in `#:cargo-build-flags`, `#:features` or similar).
- `inputs` with `nettle`; we will swap it for `openssl`.
- how the Rust dependencies are provided (in current Guix, crate inputs are
  generated from the project's `Cargo.lock`).

Guix packaging in one sentence: a package is a value with a **source**, a
**build system** with arguments, and **inputs**; Guix turns it into a
derivation that builds in a sandbox with only those inputs.

## 2. Check upstream

In the sq release you choose (1.4.0 or newer with post-quantum support):

- `Cargo.toml`: the feature that selects OpenSSL (expected `crypto-openssl`)
  and the default features you must turn off (Nettle).
- `NEWS`: confirm ML-DSA-65+Ed25519 (RFC 9980) support.

## 3. Write the package (in the channel)

File `.guix/modules/fidi/packages/sequoia.scm`. Shape (fill the real values
from steps 1 and 2; names in angle brackets are placeholders):

```scheme
(define-module (fidi packages sequoia)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix utils)
  #:use-module (gnu packages sequoia)
  #:use-module (gnu packages tls)
  #:use-module (gnu packages pkg-config)
  #:export (sequoia-sq-pqc))

(define-public sequoia-sq-pqc
  (package
    (inherit sequoia-sq)
    (name "sequoia-sq-pqc")
    (version "<1.4.x>")
    (source (origin (inherit (package-source sequoia-sq))
                    (uri <new crate or tarball URL>)
                    (sha256 (base32 "<from guix download>"))))
    (arguments
     (substitute-keyword-arguments (package-arguments sequoia-sq)
       ;; Swap the backend: OpenSSL instead of Nettle.  Copy the exact
       ;; mechanism Guix uses for Nettle in step 1.
       ((#:cargo-build-flags flags ''())
        ''("--release" "--no-default-features" "--features" "crypto-openssl"))))
    (inputs (modify-inputs (package-inputs sequoia-sq)
              (delete "nettle")
              (append openssl)))           ; Guix's openssl is 3.5.7
    (native-inputs (modify-inputs (package-native-inputs sequoia-sq)
                     (append pkg-config)))))
```

Rust dependencies for the new version: generate them from sq's `Cargo.lock`
with Guix's crate importer (`guix import crate --help` shows the lockfile
options on your Guix revision) into a module in our channel, and reference it
the way Guix's own `sequoia-sq` does.

**Fail-fast warning for us:** a channel module that does not compile breaks
`guix pull` for everyone who follows the channel. Never commit the module
before step 4 succeeds.

## 4. Build it

```sh
guix build -L .guix/modules sequoia-sq-pqc
```

`-L .guix/modules` adds our channel's modules to the search path without
pulling. Under the Q-day game (rule Q6) the trusted build is:

```sh
guix build -L .guix/modules --no-substitutes sequoia-sq-pqc
```

That builds everything from source, including the Rust compiler (Guix
bootstraps Rust through a long chain from mrustc). Expect hours on the VPS the
first time; later builds reuse the store.

## 5. Prove it works (smoke test)

```sh
guix shell -L .guix/modules sequoia-sq-pqc guile guile-json -- \
  guile -L guile tests/sq-pqc-smoke.scm
```

`tests/sq-pqc-smoke.scm` (Guile, policy P1) does, in a throwaway `--home`:

1. `sq version` must mention OpenSSL;
2. generate a test key with `--profile rfc9580 --cipher-suite mldsa65-ed25519`;
3. `sq inspect` must show ML-DSA;
4. sign a file, verify with that key: must pass;
5. change one byte, verify again: must FAIL;
6. sign with a classical key (`--cipher-suite cv25519`), verify against the
   ML-DSA key: must FAIL.

If any step behaves differently, the test fails fast. If a flag is wrong for
your sq version, the test also fails: fix the flag from `sq <command> --help`,
do not weaken the test.

## 6. Switch FIDI over

- In `.guix/modules/fidi/packages/utilities.scm`, make `sequoia-sq-pqc` the
  default `#:sq` of `pqc-verified-origin`.
- In `suite.scm`, use `sequoia-sq-pqc` as the input of `fidi`.
- `bin/fidi check` must now report `sq: pass` on a machine that has it.
- Commit, push, `guix pull`, and run the smoke test again from the pulled channel.

## Words used here

| Word | Meaning |
|---|---|
| derivation | the low-level build recipe Guix computes from a package: exact inputs, exact build script, exact output path |
| store | `/gnu/store`, where every build output lives under a name that includes the hash of its derivation |
| substitute | a pre-built store item downloaded from a server instead of built locally |
| Cargo feature | a compile-time switch in a Rust crate; here it picks the crypto backend |
| backend | the library that does the actual cryptography under Sequoia's API |
