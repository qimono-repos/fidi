;;; SPDX-License-Identifier: AGPL-3.0-or-later
;;; Run: guile -L guile tests/test-mcp.scm   (from the repository root)
(use-modules (fidi mcp) (json) (srfi srfi-64))

(define (msg json) (json-string->scm json))
(define (ref alist . keys)
  (let loop ((v alist) (ks keys))
    (if (null? ks) v (loop (assoc-ref v (car ks)) (cdr ks)))))

(test-begin "fidi-mcp")

(test-equal "initialize echoes a supported protocol version" "2025-06-18"
  (ref (handle-message (msg "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"protocolVersion\":\"2025-06-18\"}}"))
       'result 'protocolVersion))

(test-equal "initialize falls back to the newest version" "2025-11-25"
  (ref (handle-message (msg "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"protocolVersion\":\"1999-01-01\"}}"))
       'result 'protocolVersion))

(test-equal "notifications get no reply" #f
  (handle-message (msg "{\"jsonrpc\":\"2.0\",\"method\":\"notifications/initialized\"}")))

(test-equal "tools/list has seven tools" 7
  (vector-length (ref (handle-message (msg "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/list\"}"))
                      'result 'tools)))

(test-equal "unknown method is -32601" -32601
  (ref (handle-message (msg "{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"nope\"}")) 'error 'code))

(test-equal "missing tool arguments are -32602" -32602
  (ref (handle-message (msg "{\"jsonrpc\":\"2.0\",\"id\":4,\"method\":\"tools/call\",\"params\":{\"name\":\"sq_inspect\",\"arguments\":{}}}"))
       'error 'code))

(test-assert "quantum-ready answer is computed, not a constant"
  (let ((r (handle-message (msg "{\"jsonrpc\":\"2.0\",\"id\":5,\"method\":\"tools/call\",\"params\":{\"name\":\"fidi_is_quantum_ready\",\"arguments\":{}}}"))))
    (string-contains (assq-ref (vector-ref (ref r 'result 'content) 0) 'text) "badge level")))

(define (howto-text question)
  (let ((r (handle-message (msg (string-append "{\"jsonrpc\":\"2.0\",\"id\":6,\"method\":\"tools/call\",\"params\":{\"name\":\"fidi_howto\",\"arguments\":{\"question\":\"" question "\"}}}")))))
    (assq-ref (vector-ref (ref r 'result 'content) 0) 'text)))

(test-assert "howto: debugging the frontend gives the watch cheat sheet"
  (let ((t (howto-text "how do I debug the frontend of this suite?")))
    (and (string-contains t "Android watch")
         (string-contains t "code --profile ZUMI")
         (string-contains t "docs/watch-debug-live-reload.md"))))

(test-assert "howto: getting started explains the Rust probe and points to the frontend topic"
  (let ((t (howto-text "how do I get started?")))
    (and (string-contains t "fidi-pq-probe")
         (string-contains t "lab/pq-probe-hosts.txt")
         (string-contains t "cargo test")
         (string-contains t "debug-frontend"))))

(test-assert "howto: summarize_this_project gives FIDI in one page"
  (let ((t (howto-text "summarize_this_project")))
    (and (string-contains t "FIDI in one page")
         (string-contains t "ZUMI")
         (string-contains t "badge level 0"))))

(test-assert "prompts/get summarize_this_project needs no arguments"
  (let* ((r (handle-message (msg "{\"jsonrpc\":\"2.0\",\"id\":10,\"method\":\"prompts/get\",\"params\":{\"name\":\"summarize_this_project\"}}")))
         (m (vector-ref (ref r 'result 'messages) 0)))
    (string-contains (assq-ref (assq-ref m 'content) 'text) "Q-day game")))

(test-assert "howto: pairing gets the pairing answer"
  (string-contains (howto-text "how do I pair the galaxy watch with adb") "docs/pair-wear-os-watch.md"))

(test-assert "howto: no match lists the topics instead of guessing"
  (string-contains (howto-text "what is the weather") "FIDI how-to topics"))

(test-assert "howto: 'latest' does not match the tests topic"
  (string-contains (howto-text "latest news") "FIDI how-to topics"))

(test-equal "prompts/list offers howto" "howto"
  (assq-ref (vector-ref (ref (handle-message (msg "{\"jsonrpc\":\"2.0\",\"id\":7,\"method\":\"prompts/list\"}")) 'result 'prompts) 0) 'name))

(test-assert "prompts/get howto returns the answer as a user message"
  (let* ((r (handle-message (msg "{\"jsonrpc\":\"2.0\",\"id\":8,\"method\":\"prompts/get\",\"params\":{\"name\":\"howto\",\"arguments\":{\"question\":\"debug the frontend\"}}}")))
         (m (vector-ref (ref r 'result 'messages) 0)))
    (and (equal? (assq-ref m 'role) "user")
         (string-contains (assq-ref (assq-ref m 'content) 'text) "flutter run"))))

(test-equal "unknown prompt is -32602" -32602
  (ref (handle-message (msg "{\"jsonrpc\":\"2.0\",\"id\":9,\"method\":\"prompts/get\",\"params\":{\"name\":\"nope\"}}")) 'error 'code))

(define fails (test-runner-fail-count (test-runner-current)))
(test-end "fidi-mcp")
(exit (zero? fails))
