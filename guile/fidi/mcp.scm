;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; Copyright (C) 2026 Albert Gruning
;;; SPDX-License-Identifier: AGPL-3.0-or-later

(define-module (fidi mcp)
  #:use-module (fidi check)
  #:use-module (fidi howto)
  #:use-module (fidi process)
  #:use-module (json)
  #:use-module (ice-9 rdelim)
  #:use-module (ice-9 match)
  #:use-module (srfi srfi-1)
  #:export (run-mcp-server
            handle-message
            %fidi-version))

;;; A Model Context Protocol (MCP) server in Guile, written directly against
;;; the protocol: JSON-RPC 2.0, one JSON object per line over stdio.  No MCP
;;; SDK exists for Guile, and that is fine: the stdio transport is small.
;;;
;;; Rules that keep it correct:
;;;   * standard output carries protocol messages only; logs go to stderr;
;;;   * a message without "id" is a notification and gets no reply;
;;;   * tool failures are reported as a tool result with isError = true,
;;;     protocol mistakes (unknown method, bad arguments) as JSON-RPC errors.
;;;
;;; Lifecycle implemented: initialize / notifications/initialized / ping /
;;; tools/list / tools/call / prompts/list / prompts/get (MCP revision
;;; 2025-11-25 and earlier ones).

(define %fidi-version "0.1.0.dev0")
(define %supported-protocols '("2025-11-25" "2025-06-18" "2025-03-26"))

(define (log-message . parts)
  (let ((err (current-error-port)))
    (display "fidi-mcp: " err)
    (for-each (lambda (p) (display p err)) parts)
    (newline err)))

;;; tool definitions --------------------------------------------------------

(define (schema properties required)
  `((type . "object")
    (properties . ,properties)
    (required . ,(list->vector required))))

(define (string-prop description) `((type . "string") (description . ,description)))

(define %tools
  (list
   `((name . "fidi_is_quantum_ready")
     (description . "Check, right now, whether every FIDI package is at Qimono (TM) badge level 1: release signed with the pinned ML-DSA-65+Ed25519 key and verified by sequoia-sq inside the Guix build. Returns a plain-language answer with reasons.")
     (inputSchema . ,(schema '() '())))
   `((name . "sq_version")
     (description . "Run `sq version` and report the Sequoia CLI version and crypto backend (post-quantum needs the OpenSSL backend).")
     (inputSchema . ,(schema '() '())))
   `((name . "sq_inspect")
     (description . "Inspect an OpenPGP certificate, key or signature file with `sq inspect`.")
     (inputSchema . ,(schema `((file . ,(string-prop "Path of the OpenPGP file"))) '("file"))))
   `((name . "sq_verify")
     (description . "Verify a detached signature with `sq verify`. Hard fail: any non-zero exit is reported as an error.")
     (inputSchema . ,(schema `((file . ,(string-prop "Signed file"))
                                (signature . ,(string-prop "Detached signature file"))
                                (signer_cert . ,(string-prop "Certificate that must have made the signature")))
                              '("file" "signature" "signer_cert"))))
   `((name . "arangxu_chem_h2")
     (description . "Ground-state energy of H2 (STO-3G) at one bond length: Hartree-Fock reference, exact diagonalization and VQE on the ARANGXU statevector simulator. Returns ARANGXU's JSON.")
     (inputSchema . ,(schema `((bond_angstrom . ((type . "number") (description . "Bond length in angstrom, a fixture grid value such as 0.735")))
                                (shots . ((type . "integer") (description . "Optional finite-shot estimation"))))
                              '())))
   `((name . "fidi_howto")
     (description . "Short how-to answers about the FIDI suite: the few commands, in order, and the doc page with the details. Topics: summarize_this_project (FIDI in one page), getting started (the Rust probe and the web page list), debug the frontend (ZUMI) on the watch with live reload, pair a watch, check quantum-readiness, run the tests, set up a machine. With no question, or one that matches nothing, it lists the topics.")
     (inputSchema . ,(schema `((question . ,(string-prop "The question, in plain words, e.g. how do I debug the frontend?"))) '())))
   `((name . "arangxu_chem_scan")
     (description . "H2 dissociation curve over the fixture grid (0.30 to 2.50 angstrom): Hartree-Fock, exact and VQE energies per bond length. Returns ARANGXU's JSON.")
     (inputSchema . ,(schema '() '())))))

(define (tool-names) (map (lambda (t) (assq-ref t 'name)) %tools))

;;; tool implementations ------------------------------------------------------

(define (text-result text error?)
  `((content . #(((type . "text") (text . ,text))))
    (isError . ,error?)))

(define (sq-result args)
  (if (not (program-available? "sq"))
      (text-result "sq (sequoia-sq) is not on PATH." #t)
      (call-with-values (lambda () (run-command "sq" args))
        (lambda (code out)
          (text-result (if (zero? code) out (format #f "sq exited ~a\n~a" code out))
                       (not (zero? code)))))))

(define (arangxu-command)
  ;; FIDI_ARANGXU overrides the command, e.g. "python3 -m arangxu" in a checkout.
  (let ((cmd (or (getenv "FIDI_ARANGXU") "arangxu")))
    (string-tokenize cmd)))

(define (arangxu-result args)
  (let ((cmd (arangxu-command)))
    (call-with-values (lambda () (run-command (car cmd) (append (cdr cmd) args)))
      (lambda (code out)
        (text-result (if (zero? code) out (format #f "arangxu exited ~a\n~a" code out))
                     (not (zero? code)))))))

(define (argument args key)
  (let ((v (and (pair? args) (assoc-ref args key))))
    (if (eq? v 'null) #f v)))

(define (call-tool name args)
  (match name
    ("fidi_is_quantum_ready"
     (let ((result (check-suite)))
       (text-result (string-append (check-result->text result) "\n"
                                   (scm->json-string result))
                    #f)))
    ("sq_version" (sq-result '("version")))
    ("sq_inspect" (sq-result (list "inspect" (argument args "file"))))
    ("sq_verify"
     (sq-result (list "verify"
                      "--signer-file" (argument args "signer_cert")
                      "--signature-file" (argument args "signature")
                      (argument args "file"))))
    ("arangxu_chem_h2"
     (let ((bond (argument args "bond_angstrom"))
           (shots (argument args "shots")))
       (arangxu-result
        (append '("chem" "h2" "--solver" "all" "--json")
                (if bond (list "--bond" (number->string bond)) '())
                (if shots (list "--shots" (number->string shots)) '())))))
    ("fidi_howto"
     (call-with-values (lambda () (howto-answer (argument args "question")))
       (lambda (text topic) (text-result text #f))))
    ("arangxu_chem_scan" (arangxu-result '("chem" "scan" "h2" "--json")))))

;;; prompts ------------------------------------------------------------------
;;; Clients show MCP prompts as slash commands (Claude Code: /mcp__fidi__howto),
;;; so "how do I debug the frontend?" works without the model choosing a tool.

(define %prompts
  (list `((name . "howto")
          (title . "FIDI how-to")
          (description . "Ask FIDI how to do something in the suite, e.g. how do I debug the frontend?")
          (arguments . #(((name . "question")
                          (description . "Your question in plain words")
                          (required . #f)))))
        `((name . "summarize_this_project")
          (title . "Summarize this project")
          (description . "FIDI in one page: what it is, the suite members, the status, where to go next.")
          (arguments . #()))))

(define (get-prompt name args)
  (call-with-values (lambda () (howto-answer (argument args "question")))
    (lambda (text topic)
      `((description . "FIDI how-to")
        (messages . #(((role . "user")
                       (content . ((type . "text")
                                   (text . ,(string-append
                                             "Answer my question with this cheat sheet from the FIDI suite, as it is:\n\n"
                                             text)))))))))))

(define (missing-required name args)
  "Names of required arguments of tool NAME that ARGS lacks."
  (let* ((tool (find (lambda (t) (equal? (assq-ref t 'name) name)) %tools))
         (required (vector->list (assq-ref (assq-ref tool 'inputSchema) 'required))))
    (filter (lambda (k) (not (string? (argument args k)))) required)))

;;; JSON-RPC ------------------------------------------------------------------

(define (reply id result) `((jsonrpc . "2.0") (id . ,id) (result . ,result)))
(define (error-reply id code message)
  `((jsonrpc . "2.0") (id . ,id) (error . ((code . ,code) (message . ,message)))))

(define (handle-request id method params)
  (match method
    ("initialize"
     (let* ((asked (argument params "protocolVersion"))
            (version (if (member asked %supported-protocols) asked (car %supported-protocols))))
       (reply id `((protocolVersion . ,version)
                   (capabilities . ((tools . ((listChanged . #f)))
                                     (prompts . ((listChanged . #f)))))
                   (serverInfo . ((name . "fidi") (title . "FIDI by Qimono (TM)")
                                  (version . ,%fidi-version)))
                   (instructions . "FIDI checks whether the Qimono (TM) package suite is quantum-ready (post-quantum signed releases) runs ARANGXU chemistry demos, and answers how-to questions about the suite (fidi_howto, or the howto prompt).")))))
    ("ping" (reply id '()))
    ("tools/list" (reply id `((tools . ,(list->vector %tools)))))
    ("tools/call"
     (let ((name (argument params "name"))
           (args (or (argument params "arguments") '())))
       (cond
        ((not (member name (tool-names)))
         (error-reply id -32602 (format #f "unknown tool: ~a" name)))
        ((pair? (missing-required name args))
         (error-reply id -32602 (format #f "missing arguments for ~a: ~a" name
                                        (string-join (missing-required name args) ", "))))
        (else (reply id (call-tool name args))))))
    ("prompts/list" (reply id `((prompts . ,(list->vector %prompts)))))
    ("prompts/get"
     (let ((name (argument params "name")))
       (cond
        ((equal? name "howto")
         (reply id (get-prompt name (or (argument params "arguments") '()))))
        ((equal? name "summarize_this_project")
         (reply id (get-prompt name '(("question" . "summarize_this_project")))))
        (else
         (error-reply id -32602 (format #f "unknown prompt: ~a" name))))))
    (_ (error-reply id -32601 (format #f "method not found: ~a" method)))))

(define (handle-message msg)
  "Return the reply alist for MSG, or #f for notifications."
  (let ((id (assoc-ref msg "id"))
        (method (assoc-ref msg "method"))
        (params (or (assoc-ref msg "params") '())))
    (cond
     ((not (assoc "id" msg)) #f)             ; notification: never answered
     ((not (string? method)) (error-reply id -32600 "invalid request"))
     (else
      (catch #t
        (lambda () (handle-request id method params))
        (lambda (key . rest)
          (log-message "internal error in " method ": " key " " rest)
          (error-reply id -32603 (format #f "internal error: ~a" key))))))))

(define (run-mcp-server)
  (log-message "FIDI MCP server " %fidi-version " on stdio")
  (let loop ()
    (let ((line (read-line (current-input-port))))
      (unless (eof-object? line)
        (unless (string-null? (string-trim-both line))
          (let ((answer
                 (catch #t
                   (lambda ()
                     (let ((msg (json-string->scm line)))
                       (if (pair? msg)
                           (handle-message msg)
                           (error-reply 'null -32600 "invalid request"))))
                   (lambda _ (error-reply 'null -32700 "parse error")))))
            (when answer
              (display (scm->json-string answer))
              (newline)
              (force-output))))
        (loop)))))
