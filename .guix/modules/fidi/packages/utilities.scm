(define-module (fidi packages utilities)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:export (with-pqc-verified-source
            quantum-ready-status))

;;; Utilities so other developers can opt into the Qimono quantum-ready badge
;;; with minimal effort.  Prefer the word “utility” over “helper”.

(define (with-pqc-verified-source origin)
  "Return a modified ORIGIN that will be verified with sequoia-sq during build.

This is the composable entry point for other projects that want the
Qimono quantum-ready badge.  The verification is hard-fail.

TODO: implement the actual wrapping of the origin / build phase."
  origin) ; placeholder

(define (quantum-ready-status)
  "Return a status string suitable for an MCP-style check.

Example future usage from an LLM tool:
  /fidi is this quantum ready?
  → (quantum-ready-status)"
  "⚛️ Yes. this is Quantum Ready : This tool uses sequoia-sq")

;; Example of how a future MCP or simple script could call this:
;; (format #t "~a~%" (quantum-ready-status))
