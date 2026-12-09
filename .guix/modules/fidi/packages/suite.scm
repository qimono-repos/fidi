;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; Copyright (C) 2026 Albert Gruning
;;; SPDX-License-Identifier: AGPL-3.0-or-later

(define-module (fidi packages suite)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix build-system copy)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages guile)
  #:use-module (gnu packages sequoia)
  #:use-module (fidi packages utilities)
  #:use-module (fidi packages arangxu)
  #:export (fidi fidi-suite))

;;; Packages are built from signed release tarballs, never from the channel's
;;; working tree.  Channel commits are authenticated with classical OpenPGP
;;; signatures only (Guix has no post-quantum channel authentication yet), so
;;; building from the tree would reduce FIDI's guarantee to Ed25519.  The
;;; release tarball plus its ML-DSA signature keeps the guarantee post-quantum.
;;;
;;; The sha256 values below are placeholders until the first release; with
;;; them the download fails, so the package is (correctly) not buildable yet.
;;; docs/release.md fills them in.

(define %fidi-version "0.1.0")

(define (fidi-release-url file)
  (string-append "https://github.com/qimono-repos/fidi/releases/download/fidi-v"
                 %fidi-version "/" file))

(define-public fidi
  (package
    (name "fidi")
    (version %fidi-version)
    (source
     (pqc-verified-origin
      (string-append "fidi-" version ".tar.gz")
      (origin
        (method url-fetch)
        (uri (fidi-release-url (string-append "fidi-" version ".tar.gz")))
        (sha256 (base32 "0000000000000000000000000000000000000000000000000000")))
      (origin
        (method url-fetch)
        (uri (fidi-release-url (string-append "fidi-" version ".tar.gz.sig")))
        (sha256 (base32 "0000000000000000000000000000000000000000000000000000")))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan
      #~'(("bin/fidi" "bin/")
          ("bin/fidi.scm" "bin/")
          ("guile" "share/fidi/guile")
          ("keys" "share/fidi/keys")
          ("docs" "share/doc/fidi"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'wrap-fidi
            ;; bin/fidi finds its Guile modules through FIDI_ROOT; give it the
            ;; installed tree, guile-json, guile itself and sequoia-sq.
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let ((out (assoc-ref outputs "out")))
                (wrap-program (string-append out "/bin/fidi")
                  `("FIDI_ROOT" = (,(string-append out "/share/fidi")))
                  `("GUILE_LOAD_PATH" ":" prefix
                    (,(string-append #$(this-package-input "guile-json")
                                     "/share/guile/site/3.0")))
                  `("PATH" ":" prefix
                    (,(string-append #$(this-package-input "guile") "/bin")
                     ,(string-append #$(this-package-input "sequoia-sq") "/bin"))))))))))
    (inputs (list bash-minimal guile-3.0 guile-json-4 sequoia-sq))
    (synopsis "Check that the Qimono (TM) package suite is post-quantum signed")
    (description
     "FIDI (Esperanto for \"to trust\") is the trust layer of the Qimono (TM)
package suite.  @command{fidi check} computes whether every suite package is
at badge level 1: its release is signed with the pinned ML-DSA-65+Ed25519
Qimono (TM) key and verified by sequoia-sq during the Guix build.
@command{fidi mcp} exposes the same check, sequoia-sq commands and the ARANGXU
chemistry demos to AI assistants through the Model Context Protocol.")
    (home-page "https://github.com/qimono-repos/fidi")
    (license license:agpl3+)))

(define-public fidi-suite
  ;; Installing fidi-suite installs every suite member; it builds only when
  ;; every member's release verifies.
  (package
    (inherit fidi)
    (name "fidi-suite")
    (propagated-inputs (list fidi python-arangxu))
    (synopsis "The Qimono (TM) quantum-ready package suite")))
