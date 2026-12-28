# ImportError: qiskit/_accelerate.abi3.so: cannot allocate memory in static TLS block

- **Happens with:** Qiskit 2.6.0 on Linux x86_64, imported together with packages
  that load `libgomp` (Qiskit Aer 0.17.2, SciPy). Sometimes the message names
  `libgomp` instead of `_accelerate`: whichever loads last fails.
- **Does not happen with:** Qiskit 2.5.2.
- **Seen on:** Ubuntu with glibc 2.44 and Python from Guix, 2026-10-16.
- **Status:** reproduced on our machine. Upstream is
  [Qiskit/qiskit#17213](https://github.com/Qiskit/qiskit/issues/17213), planned for
  2.6.1 when we last read it (page of 2026-10-21). Check there first: a newer
  Qiskit may not need this.

## Cause

glibc reserves a small space for thread-local data when a program starts.
Libraries loaded later share what is left. Qiskit's `_accelerate` needs 736 bytes
of it in 2.5.2 and 1544 in 2.6.0, so the next library no longer fits.

## Fix

Set the reserve before Python starts:

```sh
export GLIBC_TUNABLES=glibc.rtld.optional_static_tls=65536
```

Or stay on the version before it: `pip install "qiskit<2.6"`.

## Check

```sh
python -c "import scipy, qiskit, qiskit_aer; print('ok')"
```

It fails with the error above without the variable, and prints `ok` with it.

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

SIGNED Claude Opus 5.6, from the journal of 2026-10-16, on 2026-12-28. The
one-line `export` is the short form of our shim and was not run again for this page.
