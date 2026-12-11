;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; Copyright (C) 2026 Albert Gruning
;;; SPDX-License-Identifier: AGPL-3.0-or-later

(define-module (fidi pq-probe)
  #:use-module (fidi process)
  #:use-module (ice-9 regex)
  #:use-module (ice-9 format)
  #:use-module (srfi srfi-1)
  #:export (probe-host
            probe-result->csv-line
            csv-header
            whitelist-markdown))

;;; Probe one host the way a post-quantum-only client would: offer ONLY the
;;; hybrid group X25519MLKEM768 and see whether the handshake completes.
;;;
;;;   pq        the server negotiated X25519MLKEM768 (whitelist)
;;;   classical the server answered but has no ML-KEM: handshake failure
;;;   down      no TCP connection or timeout (not a verdict about the server)
;;;
;;; It also records the certificate signature type ("Peer signature type"),
;;; so the table shows both halves of the handshake: key exchange (ML-KEM or
;;; not) and authentication (today almost always ECDSA or RSA, classical).

(define %group "X25519MLKEM768")

(define (field rx text)
  (let ((m (string-match rx text)))
    (and m (string-trim-both (match:substring m 1)))))

(define* (probe-host host #:key (port 443) (timeout 10) (openssl "openssl"))
  "Return an alist describing HOST: status, group, signature, detail."
  (call-with-values
      (lambda ()
        (run-command "sh"
                     (list "-c"
                           (format #f "timeout ~a ~a s_client -connect ~a:~a -servername ~a -groups ~a </dev/null"
                                   timeout openssl host port host %group))))
    (lambda (code out)
      (let ((group (field "Negotiated TLS1.3 group: ([^\n]*)" out))
            (sig (field "Peer signature type: ([^\n]*)" out)))
        (cond
         ((and group (string=? group %group))
          `((host . ,host) (status . "pq") (group . ,group) (signature . ,(or sig "?"))
            (detail . "")))
         ((or (string-contains out "handshake failure")
              (string-contains out "alert number 40")
              (string-contains out "no suitable key share")
              (string-contains out "unsupported"))
          `((host . ,host) (status . "classical") (group . "") (signature . "")
            (detail . "refused a post-quantum-only offer")))
         (else
          `((host . ,host) (status . "down") (group . ,(or group "")) (signature . ,(or sig ""))
            (detail . ,(if (= code 124) "timeout" "no TLS handshake")))))))))

(define csv-header "host,status,group,signature,detail,tested_at")

(define (csv-escape s)
  (if (string-index s #\,) (string-append "\"" s "\"") s))

(define (probe-result->csv-line r stamp)
  (string-append
   (string-join (map (lambda (k) (csv-escape (assq-ref r k)))
                     '(host status group signature detail))
                ",")
   "," stamp))

(define (whitelist-markdown results stamp)
  "A Markdown report: the whitelist first, then the rest."
  (define (rows status)
    (filter (lambda (r) (string=? (assq-ref r 'status) status)) results))
  (define (table rs)
    (string-append
     "| Host | Key exchange | Certificate signature |\n|---|---|---|\n"
     (string-concatenate
      (map (lambda (r)
             (format #f "| ~a | ~a | ~a |\n" (assq-ref r 'host)
                     (if (string=? (assq-ref r 'group) "") "classical only" (assq-ref r 'group))
                     (if (string=? (assq-ref r 'signature) "") "-" (assq-ref r 'signature))))
           rs))))
  (let* ((pq (rows "pq")) (cl (rows "classical")) (dn (rows "down"))
         (tested (+ (length pq) (length cl))))
    (string-append
     "# Post-quantum whitelist (Qimono (TM) PQ lab)\n\n"
     (format #f "Probed ~a. A client offered only `~a`.\n\n" stamp %group)
     (format #f "**~a of ~a reachable hosts (~a%) completed a post-quantum-only handshake.**\n\n"
             (length pq) tested
             (if (zero? tested) 0 (round (/ (* 100 (length pq)) tested))))
     "## Whitelist: post-quantum key exchange\n\n" (table pq)
     "\n## Refused a post-quantum-only client\n\n" (table cl)
     (if (null? dn) ""
         (string-append "\n## Not reachable during the probe\n\n"
                        (string-join (map (lambda (r) (string-append "- " (assq-ref r 'host)
                                                                     " (" (assq-ref r 'detail) ")"))
                                          dn)
                                     "\n")
                        "\n"))
     "\nKey exchange protects secrecy against harvest-now-decrypt-later. The certificate\n"
     "signature column is authentication, still classical on the public web until\n"
     "post-quantum certificates (Merkle Tree Certificates) ship.\n")))
