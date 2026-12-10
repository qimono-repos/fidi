;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; SPDX-License-Identifier: AGPL-3.0-or-later
;;;
;;; Smoke test for a post-quantum capable sq (docs/howto-package-sequoia-sq-pqc.md).
;;; Run from the repository root, with sq on PATH:
;;;   guile -L guile tests/sq-pqc-smoke.scm
;;;
;;; Fail fast: the first unexpected result stops the test with exit code 1.
;;; Flags follow sq 1.4; if your sq rejects one, fix the flag from
;;; `sq <command> --help`, never weaken the expectation.

(use-modules (fidi process) (ice-9 format))

(define (fail fmt . args)
  (format (current-error-port) "FAIL  ~?~%" fmt args)
  (exit 1))

(define (pass msg) (format #t "PASS  ~a~%" msg))

(define home
  (let ((dir (string-append (or (getenv "TMPDIR") "/tmp")
                            "/fidi-sq-smoke-" (number->string (getpid)))))
    (mkdir dir)
    dir))

(define (path name) (string-append home "/" name))

(define (sq . args)
  "Run sq with its state confined to HOME.  Return (code . output)."
  (call-with-values (lambda () (run-command "sq" (cons* "--home" (path "sq-home") args)))
    cons))

(define (must-succeed what result)
  (unless (zero? (car result)) (fail "~a: sq exited ~a~%~a" what (car result) (cdr result)))
  (pass what))

(define (must-fail what result)
  (when (zero? (car result)) (fail "~a: sq accepted it, expected a failure" what))
  (pass what))

(define (write-file name text)
  (call-with-output-file (path name) (lambda (p) (display text p))))

(unless (program-available? "sq") (fail "sq is not on PATH"))

;; 1. OpenSSL backend
(let ((v (sq "version")))
  (must-succeed "sq version runs" v)
  (unless (string-contains (string-downcase (cdr v)) "openssl")
    (fail "sq is not built with the OpenSSL backend:~%~a" (cdr v)))
  (pass "sq uses the OpenSSL backend"))

;; 2. Post-quantum and classical test keys (throwaway, no password)
(must-succeed "generate an ML-DSA-65+Ed25519 test key"
  (sq "key" "generate" "--own-key" "--without-password"
      "--name" "FIDI smoke test" "--email" "pqc-test@example.org"
      "--profile" "rfc9580" "--cipher-suite" "mldsa65-ed25519"
      "--output" (path "pq.key") "--rev-cert" (path "pq.rev")))
(must-succeed "generate a classical cv25519 test key"
  (sq "key" "generate" "--own-key" "--without-password"
      "--name" "FIDI classical" "--email" "classical-test@example.org"
      "--cipher-suite" "cv25519"
      "--output" (path "classical.key") "--rev-cert" (path "classical.rev")))

;; 3. The PQ key really is ML-DSA
(let ((r (sq "inspect" (path "pq.key"))))
  (must-succeed "inspect the PQ key" r)
  (let ((t (string-downcase (cdr r))))
    (unless (or (string-contains t "mldsa") (string-contains t "ml-dsa"))
      (fail "sq inspect shows no ML-DSA:~%~a" (cdr r))))
  (pass "the PQ key is ML-DSA based"))

;; 4. Sign and verify
(write-file "release.tar" "pretend this is a release tarball\n")
(must-succeed "sign with the PQ key"
  (sq "sign" "--signer-file" (path "pq.key")
      "--signature-file" (path "release.tar.sig") (path "release.tar")))
(must-succeed "verify the PQ signature"
  (sq "verify" "--signer-file" (path "pq.key")
      "--signature-file" (path "release.tar.sig") (path "release.tar")))

;; 5. Tampering must fail
(write-file "release.tar" "pretend this is a release tarball!\n")
(must-fail "a tampered file is rejected"
  (sq "verify" "--signer-file" (path "pq.key")
      "--signature-file" (path "release.tar.sig") (path "release.tar")))

;; 6. A classical signature must not pass the pinned PQ key
(write-file "other.tar" "another file\n")
(must-succeed "sign with the classical key"
  (sq "sign" "--signer-file" (path "classical.key")
      "--signature-file" (path "other.tar.sig") (path "other.tar")))
(must-fail "a classical signature does not verify against the pinned PQ key"
  (sq "verify" "--signer-file" (path "pq.key")
      "--signature-file" (path "other.tar.sig") (path "other.tar")))

(format #t "~%All checks passed. Test files in ~a (throwaway keys, safe to delete).~%" home)
(exit 0)
