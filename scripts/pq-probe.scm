#!/usr/bin/env -S guile --no-auto-compile -L guile -s
!#
;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; Copyright (C) 2026 Albert Gruning
;;; SPDX-License-Identifier: AGPL-3.0-or-later
;;;
;;; pq-probe: build the post-quantum whitelist.
;;;
;;;   guile -L guile --no-auto-compile scripts/pq-probe.scm lab/pq-probe-hosts.txt out/
;;;
;;; Reads one host per line (# comments allowed), probes each with an
;;; OpenSSL 3.5+ client that offers only X25519MLKEM768, and writes
;;; out/pq-probe.csv and out/pq-whitelist.md. Needs OpenSSL 3.5+: an older
;;; openssl cannot offer ML-KEM, so the script stops instead of reporting
;;; every host as classical (fail fast).

(use-modules (fidi pq-probe) (fidi process)
             (ice-9 rdelim) (ice-9 format) (srfi srfi-1) (srfi srfi-19))

(define (die msg)
  (format (current-error-port) "pq-probe: ~a~%" msg)
  (exit 1))

(define (read-hosts file)
  (call-with-input-file file
    (lambda (port)
      (let loop ((acc '()))
        (let ((line (read-line port)))
          (if (eof-object? line)
              (reverse acc)
              (let ((h (string-trim-both (car (string-split line #\#)))))
                (loop (if (string-null? h) acc (cons h acc))))))))))

(define (main args)
  (unless (= (length args) 3)
    (die "usage: pq-probe.scm HOSTS-FILE OUT-DIR"))
  (let ((hosts (read-hosts (cadr args)))
        (out (caddr args)))
    (call-with-values (lambda () (run-command "openssl" '("list" "-kem-algorithms")))
      (lambda (code text)
        (unless (and (zero? code) (string-contains text "ML-KEM-768"))
          (die "this openssl has no ML-KEM-768 (need OpenSSL 3.5+)"))))
    (unless (file-exists? out) (mkdir out))
    (let* ((stamp (date->string (current-date 0) "~Y-~m-~dT~H:~M:~SZ"))
           (results (map (lambda (h)
                           (let ((r (probe-host h)))
                             (format #t "~10a ~a~%" (assq-ref r 'status) h)
                             r))
                         hosts)))
      (call-with-output-file (string-append out "/pq-probe.csv")
        (lambda (p)
          (display csv-header p) (newline p)
          (for-each (lambda (r) (display (probe-result->csv-line r stamp) p) (newline p))
                    results)))
      (call-with-output-file (string-append out "/pq-whitelist.md")
        (lambda (p) (display (whitelist-markdown results stamp) p)))
      (format #t "~%~a post-quantum, ~a classical, ~a down. Wrote ~a/pq-whitelist.md~%"
              (count (lambda (r) (string=? (assq-ref r 'status) "pq")) results)
              (count (lambda (r) (string=? (assq-ref r 'status) "classical")) results)
              (count (lambda (r) (string=? (assq-ref r 'status) "down")) results)
              out))))

(main (command-line))
