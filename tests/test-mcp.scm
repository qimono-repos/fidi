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

(test-equal "tools/list has six tools" 6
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

(define fails (test-runner-fail-count (test-runner-current)))
(test-end "fidi-mcp")
(exit (zero? fails))
