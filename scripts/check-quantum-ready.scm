#!/usr/bin/env -S guile --no-auto-compile -L guile -s
!#
;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; SPDX-License-Identifier: AGPL-3.0-or-later
;;;
;;; Print the computed quantum-ready status of the suite (same answer as the
;;; MCP tool fidi_is_quantum_ready and `fidi check`).
;;; Usage, from the repository root: guile -L guile scripts/check-quantum-ready.scm

(use-modules (fidi check))
(let ((result (check-suite)))
  (display (check-result->text result))
  (exit (if (assq-ref result 'ready) 0 1)))
