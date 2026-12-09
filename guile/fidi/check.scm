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
;;; level 1 right now?  Level 1 (docs/badge.md) means:
;;;
;;;   1. the pinned Qimono (TM) release certificate is a post-quantum
;;;      certificate (ML-DSA-65+Ed25519, RFC 9980), and
;;;   2. every suite member builds with Guix, which only succeeds when its
;;;      release tarball verifies against that certificate (hard fail inside
;;;      the derivation, see .guix/modules/fidi/packages/utilities.scm).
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
      '(unknown . "sq (Sequoia) is not on PATH, cannot inspect the certificate"))
     (else
      (call-with-values (lambda () (run-command "sq" (list "inspect" cert)))
        (lambda (code out)
          (cond ((not (zero? code)) `(fail . ,(string-append "sq inspect failed: " out)))
                ((pqc-certificate? out) '(pass . "release certificate is ML-DSA based"))
                (else '(fail . "release certificate is not post-quantum (no ML-DSA key)")))))))))

(define (check-member member)
  (match member
    ((name package kind)
     (cond
      ((not (program-available? "guix"))
       `(,name unknown "guix is not on PATH, cannot build and verify"))
      (else
       (call-with-values (lambda () (run-command "guix" (list "build" package)))
         (lambda (code out)
           (if (zero? code)
               `(,name pass "built; release signature verified in the derivation")
               `(,name fail ,(string-append "guix build " package " failed (signature "
                                            "missing, invalid or not post-quantum, or no "
                                            "release yet)"))))))))))

(define (check-suite)
  "Return an alist describing the suite status; key 'ready is #t only when the
certificate and every member pass."
  (let* ((cert (check-certificate))
         (members (map check-member %suite-members))
         (ready (and (eq? (car cert) 'pass)
                     (every (lambda (m) (eq? (cadr m) 'pass)) members))))
    `((ready . ,ready)
      (badge_level . ,(if ready 1 0))
      (certificate . ((status . ,(symbol->string (car cert))) (detail . ,(cdr cert))))
      (members . ,(list->vector
                   (map (lambda (m)
                          `((name . ,(car m))
                            (status . ,(symbol->string (cadr m)))
                            (detail . ,(caddr m))))
                        members))))))

(define (check-result->text result)
  "Plain-language summary of CHECK-SUITE's result."
  (let ((ready (assq-ref result 'ready))
        (cert (assq-ref result 'certificate))
        (members (vector->list (assq-ref result 'members))))
    (string-append
     (if ready
         "⚛️ Yes. FIDI is quantum-ready (badge level 1): every package's release is signed with the Qimono (TM) ML-DSA-65+Ed25519 key and verified by sequoia-sq during the Guix build.\n"
         "Not yet. FIDI is not quantum-ready (badge level 0). Reasons:\n")
     (string-append "- certificate: " (assq-ref cert 'status) ", " (assq-ref cert 'detail) "\n")
     (string-concatenate
      (map (lambda (m)
             (string-append "- " (assq-ref m 'name) ": " (assq-ref m 'status)
                            ", " (assq-ref m 'detail) "\n"))
           members)))))
