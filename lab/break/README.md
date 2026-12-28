# The break lab

Break things on purpose, on real machines, and keep what explodes.

```sh
bb lab/break/break.clj lab/break/probes/qiskit.edn --machine NAME
bb lab/break/break.clj lab/break/probes/qiskit.edn --machine NAME --installer pip --python 3.12
```

It runs old and new code against many versions of a package and writes a table
in `results/`. Each version gets a throwaway environment. It needs Babashka, and
uv or plain Python. Give `NAME` a role ("windows-arm64"), not a private host name:
this repository is public.

- **Tested:** Linux x86_64, with uv and with pip.
- **Not tested yet:** Windows, macOS, ARM64, Guix, Podman. Those runs are the point
  of the lab; plain pip on Windows and macOS comes first.

A new subject is a new file in `probes/`. An error that needs more than a table
row gets its own page in [wiki/fixes](../../wiki/fixes/index.md).
