;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; Copyright (C) 2026 Albert Gruning
;;; SPDX-License-Identifier: AGPL-3.0-or-later

(define-module (fidi packages arangxu)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix build-system pyproject)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages python-build)
  #:use-module (gnu packages python-science)
  #:use-module (gnu packages python-xyz)
  #:use-module (fidi packages utilities)
  #:export (python-arangxu))

;;; ARANGXU lives in fidi/arangxu/ and is released as its own tarball
;;; (tag arangxu-v<version>, see docs/release.md), signed with the Qimono (TM)
;;; release key.  NumPy and SciPy come from Guix, built from source.

(define %arangxu-version "0.1.0")

(define (arangxu-release-url file)
  (string-append "https://github.com/qimono-repos/fidi/releases/download/arangxu-v"
                 %arangxu-version "/" file))

(define-public python-arangxu
  (package
    (name "python-arangxu")
    (version %arangxu-version)
    (source
     (pqc-verified-origin
      (string-append "arangxu-" version ".tar.gz")
      (origin
        (method url-fetch)
        (uri (arangxu-release-url (string-append "arangxu-" version ".tar.gz")))
        ;; Placeholder until the first release (docs/release.md).
        (sha256 (base32 "0000000000000000000000000000000000000000000000000000")))
      (origin
        (method url-fetch)
        (uri (arangxu-release-url (string-append "arangxu-" version ".tar.gz.sig")))
        (sha256 (base32 "0000000000000000000000000000000000000000000000000000")))))
    (build-system pyproject-build-system)
    (arguments
     (list
      #:phases
      #~(modify-phases %standard-phases
          (replace 'check
            ;; ARANGXU's suite uses the standard library unittest runner.
            (lambda* (#:key tests? #:allow-other-keys)
              (when tests?
                (invoke "python" "-m" "unittest" "discover" "-s" "tests" "-v")))))))
    (native-inputs (list python-setuptools python-wheel))
    (propagated-inputs (list python-numpy python-scipy))
    (synopsis "Lowest-energy arrangements with classical and quantum solvers")
    (description
     "ARANGXU by Qimono (TM) computes ground-state energies of small molecules
(H2 in STO-3G) with exact diagonalization and the variational quantum
eigensolver (VQE) on its own NumPy statevector simulator, side by side.
Fleet routing with QAOA follows in a later release.")
    (home-page "https://github.com/qimono-repos/fidi/tree/trunk/arangxu")
    (license license:agpl3+)))
