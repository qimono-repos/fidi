;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; Copyright (C) 2026 Albert Gruning
;;; SPDX-License-Identifier: AGPL-3.0-or-later

(define-module (fidi check)
  #:use-module (fidi process)
  #:use-module (ice-9 match)
  #:use-module (srfi srfi-1)
  #:export (%suite-members
            fidi-root
            release-certificate
            check-suite
            check-result->text))

;;; The suite check answers one question: is every FIDI package at badge
;;; level 1 right now?  It plays by the Q-day game (docs/threat-model-qday.md):
;;; classical cryptography counts for nothing, and every missing piece is a
;;; failure, never a fallback.  Level 1 (Qimono-quantum-ready-badge.md) needs:
;;;
;;;   1. a post-quantum capable sq (Sequoia with the OpenSSL backend);
;;;   2. the pinned Qimono (TM) release certificate is ML-DSA based;
;;;   3. the Guix revision in use is the one Qimono (TM) pinned and attested;
;;;   4. the channel commit in use has a valid ML-DSA attestation;
;;;   5. every suite member builds with --no-substitutes, which only succeeds
;;;      when its release tarball verifies inside the derivation (a substitute
;;;      would let us skip that verification, so none are accepted).
;;;
;;; The answer is computed every time.  It is never a constant string.

(define %suite-members
  ;; (name guix-package-name kind)
  '(("fidi" "fidi" "trust layer (Guile)")
    ("arangxu" "python-arangxu" "chemistry and fleet routing engine (Python)")))

(define (fidi-root)
  "Repository or installation root.  bin/fidi sets $FIDI_ROOT to the directory
above itself; otherwise the current directory is used."
  (or (getenv "FIDI_ROOT") (getcwd)))

(define (release-certificate)
  (string-append (fidi-root) "/keys/qimono-release.cert"))

(define (pqc-certificate? text)
  ;; sq inspect names the public-key algorithm; accept the spellings used for
  ;; ML-DSA composites.  Confirm against real `sq inspect` output in P1.
  (let ((t (string-downcase text)))
    (or (string-contains t "mldsa") (string-contains t "ml-dsa"))))

(define (check-certificate)
  (let ((cert (release-certificate)))
    (cond
     ((not (file-exists? cert))
      `(fail . ,(string-append "no release certificate at " cert
                               " (the Qimono (TM) release key is not generated yet)")))
     ((not (program-available? "sq"))
      '(fail . "sq (Sequoia) is not on PATH, cannot inspect the certificate"))
     (else
      (call-with-values (lambda () (run-command "sq" (list "inspect" cert)))
        (lambda (code out)
          (cond ((not (zero? code)) `(fail . ,(string-append "sq inspect failed: " out)))
                ((pqc-certificate? out) '(pass . "release certificate is ML-DSA based"))
                (else '(fail . "release certificate is not post-quantum (no ML-DSA key)")))))))))

;; Checks 3 and 4 need the attestation format of
;; docs/proposals/channel-pqc-attestation.md, which is P1 work.  Until it
;; exists the honest answer is a failure, not a skip.
(define (check-guix-pin)
  '(fail . "Guix revision attestation not implemented yet (P1); classical guix pull authentication does not count"))

(define (check-channel-attestation)
  '(fail . "channel ML-DSA attestation not implemented yet (P1); classical commit signatures do not count"))

(define (check-sq)
  (if (not (program-available? "sq"))
      '(fail . "sq (Sequoia) is not on PATH")
      (call-with-values (lambda () (run-command "sq" '("version")))
        (lambda (code out)
          (if (and (zero? code) (string-contains (string-downcase out) "openssl"))
              '(pass . "sq uses the OpenSSL backend (needed for ML-DSA)")
              '(fail . "sq is not built with the OpenSSL backend, so it cannot verify ML-DSA (Guix's sequoia-sq uses Nettle)"))))))

(define (check-member member)
  (match member
    ((name package kind)
     (cond
      ((not (program-available? "guix"))
       `(,name fail "guix is not on PATH, cannot build and verify"))
      (else
       (call-with-values (lambda () (run-command "guix" (list "build" "--no-substitutes" package)))
         (lambda (code out)
           (if (zero? code)
               `(,name pass "built; release signature verified in the derivation")
               `(,name fail ,(string-append "guix build " package " failed (signature "
                                            "missing, invalid or not post-quantum, or no "
                                            "release yet)"))))))))))

(define (check-suite)
  "Return an alist describing the suite status; key 'ready is #t only when the
certificate and every member pass."
  (let* ((foundation `(("sq" . ,(check-sq))
                       ("certificate" . ,(check-certificate))
                       ("guix_pin" . ,(check-guix-pin))
                       ("channel_attestation" . ,(check-channel-attestation))))
         (members (map check-member %suite-members))
         (ready (and (every (lambda (f) (eq? (cadr f) 'pass)) foundation)
                     (every (lambda (m) (eq? (cadr m) 'pass)) members))))
    `((ready . ,ready)
      (badge_level . ,(if ready 1 0))
      (threat_model . "q-day game: classical cryptography counts for nothing")
      (foundation . ,(list->vector
                      (map (lambda (f)
                             `((name . ,(car f))
                               (status . ,(symbol->string (cadr f)))
                               (detail . ,(cddr f))))
                           foundation)))
      (members . ,(list->vector
                   (map (lambda (m)
                          `((name . ,(car m))
                            (status . ,(symbol->string (cadr m)))
                            (detail . ,(caddr m))))
                        members))))))

(define (check-result->text result)
  "Plain-language summary of CHECK-SUITE's result."
  (let ((ready (assq-ref result 'ready))
        (foundation (vector->list (assq-ref result 'foundation)))
        (members (vector->list (assq-ref result 'members))))
    (string-append
     (if ready
         "Yes. FIDI is quantum-ready (badge level 1, Q-day game rules): Guix and the channel are ML-DSA attested and every package release is ML-DSA signed and verified while building from source.\n"
         "Not yet. FIDI is not quantum-ready (badge level 0). Reasons:\n")
     (string-concatenate
      (map (lambda (m)
             (string-append "- " (assq-ref m 'name) ": " (assq-ref m 'status)
                            ", " (assq-ref m 'detail) "\n"))
           (append foundation members))))))
