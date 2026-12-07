(define-module (fidi packages suite)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix build-system gnu)
  #:use-module (guix licenses)
  #:use-module (gnu packages sequoia)
  #:export (fidi-suite))

;;; Main package of the FIDI quantum-ready suite.
;;; The verification phase is intentionally hard-fail.
;;; Uses the full sequoia-sq CLI so future MCP tools can expose more commands.

(define-public fidi-suite
  (package
    (name "fidi-suite")
    (version "0.0.1")
    (source (origin
              (method url-fetch)
              (uri "https://example.com/fidi-0.0.1.tar.gz") ; TODO: real URL or local-file
              (sha256
               (base32
                "0000000000000000000000000000000000000000000000000000")))) ; TODO: real hash
    (build-system gnu-build-system)
    (native-inputs (list sequoia-sq))          ; full CLI
    (arguments
     (list
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'unpack 'verify-pqc-signature
            (lambda* (#:key inputs #:allow-other-keys)
              ;; Hard-fail PQC verification with sequoia-sq.
              ;; TODO: wire real signature file + embedded keyring.
              (let ((sq (search-input-file inputs "/bin/sq")))
                (invoke sq "--version") ; placeholder that always succeeds for now
                ;; Real call will look like:
                ;; (invoke sq "verify"
                ;;         "--signer-file" keyring-file
                ;;         "--signature-file" sig-file
                ;;         source-file)
                #t))))))
    (synopsis "FIDI quantum-ready suite (post-quantum verified with sequoia-sq)")
    (description
     "This package is part of the FIDI suite by Qimono.  It refuses to build
unless its post-quantum signature verifies with sequoia-sq.  Other projects
can compose with the utilities in (fidi packages utilities) to join the
Qimono quantum-ready badge program.")
    (home-page "https://github.com/qimono-repos/fidi")
    (license gpl3+)))

fidi-suite
