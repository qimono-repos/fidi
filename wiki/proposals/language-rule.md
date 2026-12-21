# Proposal: the Qimono (TM) language rule

Status: **promoted to a Qimono (TM) policy** (2026-12-09). It applies to the
whole startup, not only FIDI, and lives in `qimono-repos/fundamento`
(`policies/P1-language.md`). This file keeps the FIDI-specific analysis.

Albert's rules:

- **Rule A:** everything that can be written in a language other than Python
  should be written in a language other than Python.
- **Rule B:** everything that can be written in Lisp should be written in Lisp.

## Reading

Rule B implies rule A for everything a Lisp can do, so in practice the pair
means "Lisp by default; Python only where Lisp cannot reasonably go; other
languages only where the platform demands them". The open point is the word
**can**: almost anything *can* be written in Lisp; the useful question is
"can, without rebuilding an ecosystem that only exists elsewhere".

## Proposed decision procedure

1. **Default: Guile.** It is Guix's own language, so it builds from source in
   the channel with no extra toolchain. FIDI follows this already.
2. **Other Lisps when the platform needs them:** Clojure on the JVM,
   ClojureDart for Flutter mobile apps, Emacs Lisp for the editor, Hy when a
   Lisp must call Python libraries directly.
3. **Non-Lisp only with a written reason**, one of:
   - the required ecosystem exists only there (Qiskit, PyTorch, PySCF and
     OpenFermion, mature NumPy/SciPy/LAPACK numerics);
   - the platform mandates the language (Swift on iOS, Kotlin on Android);
   - a performance-critical kernel (C or Rust).
4. Every exception is one line in the member's README: "Python because ...".

## What it means for ARANGXU

The M1 engine uses NumPy arrays, `numpy.linalg.eigh` and SciPy's COBYLA.
Options:

| Option | Lisp? | Cost | Notes |
|---|---|---|---|
| Keep Python (current) | no | none | exception reason: NumPy/SciPy numerics |
| Hy (Lisp syntax compiled to Python) | yes | rewrite in Hy, smaller tooling | keeps NumPy and SciPy; Guix packages Hy |
| Guile, pure | yes | write a Hermitian eigensolver (Jacobi), Nelder-Mead, statevector on f64vectors | fine for 4 to 16 qubits, slow beyond; a deep learning exercise in linear algebra |
| Guile plus LAPACK through the FFI | yes | FFI bindings to LAPACKE | fast, more plumbing |

Claude's suggestion: adopt the rule with the exception clause, keep the Python
engine for M1 and M2 under exception "NumPy/SciPy numerics", and consider a
Guile port of the M1 core as a separate study project (it would teach the
mathematics the MIT course covers: Hermitian matrices, eigenvalues, unitary
evolution). The fixture generator (PySCF, OpenFermion) stays Python in any case.

## Open questions

- Is Hy acceptable as "Lisp" under rule B?
- Does rule A apply to existing projects (PROXORA, TORCXO, RAKONTU) or only to
  new work?
