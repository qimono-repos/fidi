;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; Copyright (C) 2026 Albert Gruning
;;; SPDX-License-Identifier: AGPL-3.0-or-later

(define-module (fidi packages keyring)
  #:use-module (guix gexp)
  #:export (%qimono-release-certificate))

;;; The pinned Qimono (TM) release certificate (public part only).
;;;
;;; Embedded in the channel on purpose: whoever pulls the channel gets the
;;; certificate through the same authenticated history as the package
;;; definitions, with no network fetch at build time.  The canonical copy is
;;; keys/qimono-release.cert in the repository root, also published at
;;; https://www.qimono.online/fidi/keyring.pgp.
;;;
;;; Do not edit by hand: run `guile scripts/embed-certificate.scm` after the
;;; key ceremony (docs/key-policy.md).  #f means "no key yet", and every
;;; pqc-verified-origin then refuses to build.

(define %qimono-release-certificate-text #f)

(define %qimono-release-certificate
  (and %qimono-release-certificate-text
       (plain-file "qimono-release.cert" %qimono-release-certificate-text)))
