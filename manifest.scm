;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; SPDX-License-Identifier: AGPL-3.0-or-later
;;;
;;; Development environment for every test suite in this repository
;;; (AGENTS.md, "Commits and verification"):
;;;
;;;   guix shell -m manifest.scm
;;;
;;; Why a manifest: the suites need Guile with guile-json (MCP test),
;;; NumPy and SciPy (ARANGXU), Rust with Cargo (rust/ workspace) and the
;;; build inputs of a post-quantum sq.  One command gives all of them, from
;;; the same Guix that builds the channel, instead of per-machine installs.
;;;
;;; sq is not in this list on purpose: Guix's sequoia-sq uses Nettle, which
;;; has no ML-DSA, and the smoke test would (correctly) fail with it.  Until
;;; the channel ships sequoia-sq-pqc (P1, wiki/howto-package-sequoia-sq-pqc.md)
;;; build sq with the OpenSSL backend inside this shell, the way CI does:
;;;
;;;   cargo install --locked sequoia-sq --version 1.5.1 \
;;;     --no-default-features --features crypto-openssl \
;;;     --root ~/.local/state/qimono/sq-pqc
;;;   export PATH=~/.local/state/qimono/sq-pqc/bin:$PATH

(specifications->manifest
 (list
  ;; FIDI runtime and MCP test
  "guile"
  "guile-json"

  ;; ARANGXU (Python because NumPy and SciPy numerics, plan.md D4)
  "python"
  "python-numpy"
  "python-scipy"

  ;; rust/ workspace (pq-probe)
  "rust"
  "rust:cargo"
  "gcc-toolchain"

  ;; Build inputs of sq with the OpenSSL backend (same set as CI's smoke
  ;; job).  OpenSSL 3.5 or newer is what makes ML-DSA possible.
  "openssl"
  "pkg-config"
  "clang"
  "sqlite"
  "capnproto"
  "nettle"

  ;; Basics so Guix programs find certificates on a foreign distro
  "nss-certs"))
