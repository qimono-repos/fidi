#!/usr/bin/env -S guile --no-auto-compile -s
!#
;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; SPDX-License-Identifier: AGPL-3.0-or-later
;;;
;;; After the key ceremony (docs/key-policy.md): copy the armored public
;;; certificate from keys/qimono-release.cert into the channel module
;;; .guix/modules/fidi/packages/keyring.scm, so the channel pins exactly the
;;; file that is published.  Run from the repository root.

(use-modules (ice-9 textual-ports) (ice-9 regex))

(define cert-file "keys/qimono-release.cert")
(define module-file ".guix/modules/fidi/packages/keyring.scm")

(unless (file-exists? cert-file)
  (format (current-error-port) "missing ~a\n" cert-file)
  (exit 1))

(let* ((cert (call-with-input-file cert-file get-string-all))
       (text (call-with-input-file module-file get-string-all))
       (rx (make-regexp "\\(define %qimono-release-certificate-text[^\n]*(\n[^\n]*)*?\\)\n\n\\(define %qimono-release-certificate\n"))
       (m (regexp-exec rx text)))
  (unless (string-contains cert "BEGIN PGP PUBLIC KEY BLOCK")
    (format (current-error-port) "~a is not an armored public certificate\n" cert-file)
    (exit 1))
  (unless m
    (format (current-error-port) "could not find the certificate definition in ~a\n" module-file)
    (exit 1))
  (call-with-output-file module-file
    (lambda (port)
      (display (match:prefix m) port)
      (format port "(define %qimono-release-certificate-text\n  ~s)\n\n(define %qimono-release-certificate\n" cert)
      (display (match:suffix m) port)))
  (format #t "embedded ~a into ~a\n" cert-file module-file))
