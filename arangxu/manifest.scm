;; Development environment for ARANGXU on the Qimono (TM) Guix fleet.
;;
;;   guix shell -m manifest.scm -- python3 -m unittest discover -s tests -v
;;
;; NumPy and SciPy come from Guix itself: no pip wheels, no sitecustomize shim.
;; Post-quantum signing steps additionally need OpenSSL >= 3.5 and Sequoia
;; (sq, sqv); check `openssl version` and `sq version` before relying on them.

(specifications->manifest
 (list "python"
       "python-numpy"
       "python-scipy"
       "python-setuptools"
       "python-wheel"
       "git"))
