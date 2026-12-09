;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; Copyright (C) 2026 Albert Gruning
;;; SPDX-License-Identifier: AGPL-3.0-or-later

(use-modules (fidi check) (fidi mcp) (json) (ice-9 match))

(define (usage port)
  (display "usage: fidi check [--json] | fidi mcp | fidi version\n" port))

(define (main args)
  (match (cdr args)
    (("check") (let ((r (check-suite)))
                 (display (check-result->text r))
                 (exit (if (assq-ref r 'ready) 0 1))))
    (("check" "--json") (let ((r (check-suite)))
                          (display (scm->json-string r)) (newline)
                          (exit (if (assq-ref r 'ready) 0 1))))
    (("mcp") (run-mcp-server))
    (("version") (format #t "fidi ~a\n" %fidi-version))
    (_ (usage (current-error-port)) (exit 2))))
