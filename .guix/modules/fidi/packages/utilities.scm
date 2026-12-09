;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; Copyright (C) 2026 Albert Gruning
;;; SPDX-License-Identifier: AGPL-3.0-or-later
;;;
;;; The whole repository is AGPL-3.0-or-later (docs/licensing.md); combining
;;; it with Guix (GPL-3.0-or-later) is allowed by section 13 of both licences.

(define-module (fidi packages utilities)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (gnu packages sequoia)
  #:use-module (fidi packages keyring)
  #:export (pqc-verified-origin))

;;; Utilities so other developers can join the Qimono (TM) quantum-ready badge
;;; with one call.  Prefer the word "utility" over "helper".
;;;
;;; Why a separate derivation instead of a build phase:
;;;   * the check runs once per source, before any package build starts;
;;;   * every package that uses the source inherits the guarantee, because the
;;;     only way to obtain the verified store item is to pass the check;
;;;   * the build sandbox has no network, so the signature and the pinned
;;;     certificate are explicit inputs and the result is reproducible.

(define* (pqc-verified-origin file-name source signature
                              #:key
                              (certificate %qimono-release-certificate)
                              ;; TODO(P1): switch the default to sequoia-sq-pqc.
                              ;; Guix's sequoia-sq is built with Nettle, which has
                              ;; no ML-DSA, so with it every post-quantum signature
                              ;; fails.  That is the honest outcome until P1: the
                              ;; build stops instead of pretending.
                              (sq sequoia-sq))
  "Return a file-like object named FILE-NAME holding SOURCE (an origin), built
only if SIGNATURE (an origin with a detached OpenPGP signature) verifies with
sequoia-sq against CERTIFICATE, the pinned Qimono (TM) ML-DSA-65+Ed25519
release certificate.  Hard fail: any verification error aborts the build.

Pinning the post-quantum certificate is what makes the check post-quantum: a
signature made by any other key, classical or not, does not verify."
  (computed-file file-name
    (with-imported-modules '((guix build utils))
      #~(begin
          (use-modules (guix build utils))
          (unless #$(if certificate #t #f)
            (error "FIDI: no Qimono (TM) release certificate is pinned in (fidi packages keyring); refusing to build"))
          ;; sq keeps state under $HOME; the build sandbox has no home.
          (setenv "HOME" (getcwd))
          (invoke #$(file-append sq "/bin/sq") "verify"
                  "--signer-file" #$(or certificate (plain-file "no-certificate" ""))
                  "--signature-file" #$signature
                  #$source)
          (copy-file #$source #$output)))))
