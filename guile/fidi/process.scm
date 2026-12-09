;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; Copyright (C) 2026 Albert Gruning
;;; SPDX-License-Identifier: AGPL-3.0-or-later

(define-module (fidi process)
  #:use-module (ice-9 popen)
  #:use-module (ice-9 textual-ports)
  #:use-module (srfi srfi-1)
  #:export (run-command
            program-available?))

;;; Run external programs (sq, guix, arangxu) and capture what they print.
;;; Why a utility: the MCP server must never let a child process write to its
;;; own standard output, because standard output carries protocol data only.
;;; Child stdout is captured here; child stderr is merged into the captured
;;; text so error messages reach the caller instead of the protocol stream.

(define (shell-quote s)
  (string-append "'" (string-join (string-split s #\') "'\\''") "'"))

(define (run-command program args)
  "Run PROGRAM with ARGS (a list of strings).  Return two values: the exit
code (an integer, 127 when the program could not be started) and everything
it printed on stdout and stderr, as one string."
  (catch #t
    (lambda ()
      (let* ((command (string-join (map shell-quote (cons program args)) " "))
             (port (open-input-pipe (string-append command " 2>&1")))
             (output (get-string-all port))
             (status (close-pipe port)))
        (values (or (status:exit-val status) 1) output)))
    (lambda (key . rest)
      (values 127 (format #f "failed to start ~a: ~a ~s" program key rest)))))

(define (program-available? program)
  "True when PROGRAM can be found on PATH."
  (call-with-values (lambda () (run-command "sh" (list "-c" (string-append "command -v " (shell-quote program)))))
    (lambda (code output) (zero? code))))
