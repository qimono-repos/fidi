# ImportError: qiskit/_accelerate.abi3.so: cannot allocate memory in static TLS block

- **Happens with:** Qiskit 2.6.0 on Linux x86_64, imported together with packages
  that load `libgomp` (Qiskit Aer 0.17.2, SciPy). Sometimes the message names
  `libgomp` instead of `_accelerate`: whichever loads last fails.
- **Does not happen with:** Qiskit 2.5.2, 2.6.1 or 2.6.3, in the same test.
- **Seen on:** Ubuntu with glibc 2.44 and Python from Guix, 2026-10-16. Linux
  container with glibc 2.39 and Python 3.12 from uv, 2026-12-28.
- **Status:** reproduced, and gone in 2.6.1. Upstream issue:
  [Qiskit/qiskit#17213](https://github.com/Qiskit/qiskit/issues/17213).

## Cause

glibc reserves a small space for thread-local data when a program starts.
Libraries loaded later share what is left. Qiskit's `_accelerate` needs 736 bytes
of it in 2.5.2 and 1544 in 2.6.0, so the next library no longer fits.

## Fix

Upgrade: `pip install -U "qiskit>=2.6.1"`.

If you must stay on 2.6.0, set the reserve before Python starts:

```sh
export GLIBC_TUNABLES=glibc.rtld.optional_static_tls=65536
```

## Check

With Qiskit Aer 0.17.2 and scikit-learn installed:

```sh
python -c "import qiskit_aer, sklearn, qiskit; print('ok')"
```

On 2.6.0 it fails, and with the variable it prints `ok`. On 2.6.1 it prints `ok`
without the variable. **The import order matters:** on the same container, 2.6.0
with SciPy and Aer in two other orders did not fail. So "it works for me" proves
little here.

## What does not work, and why

- **Setting `GLIBC_TUNABLES` inside Python,** in `sitecustomize.py` for example.
  glibc reads it before Python runs. Our shim starts Python a second time instead.
- **Preloading fewer libraries.** It only moves the failure to Aer.
- **`LD_PRELOAD` with the Guix libraries.** It failed for us. Preloading the
  system `libgomp` did work for [another project](https://github.com/qBraid/qBraid/pull/1488).

## Sources

- Our fix, on the day 2.6.0 came out:
  [commit 0998fe4](https://github.com/qimono-repos/dotfiles/commit/0998fe4c8e0e5eb106729e29133494f892d6dbc2),
  journal entry P6.6 in `dotfiles/JOURNAL-P3-P5.md`.
- The byte counts: [Qrisp #976](https://github.com/eclipse-qrisp/Qrisp/pull/976).

SIGNED Claude Opus 5.6, from the journal of 2026-10-16, tested again on 2026-12-28.
