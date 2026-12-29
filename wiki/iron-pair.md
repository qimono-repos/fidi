# The Iron Pair

The Iron Pair is the smallest version of a disagreement found in nature: two spins,
two qubits, always pointing in opposite ways. It is the first Qiskit result we show on
a watch. The circuit runs on the Qiskit simulator on a computer, and the watch shows
the result.

![A Galaxy Watch5 Pro on a wrist shows "Quantum pair, 100%, opposite, up", a Qiskit result, in front of its ClojureDart source code.](../assets/compositions/iron-pair-galaxy-watch5-pro.jpg)

*Running on a Galaxy Watch5 Pro, 2026-12-29. Built with Qiskit, ClojureDart and Flutter.*

## What you see

Open `baza` and tap the text, then tap to go on.

| Pair | Looking up | Looking sideways |
|---|---|---|
| Quantum, the lowest energy state | 100% opposite | **100% opposite** |
| Ordinary, one up and one down | 100% opposite | 48% opposite, a coin toss |

The ordinary pair only agreed on up and down. The quantum pair has no direction of its
own: it only has the agreement to disagree, whichever way you look.

## Run it

```sh
uv run lab/iron-pair/iron_pair.py
```

It checks that the circuit prepares the lowest energy state of S1.S2, then writes
`baza/src/qimono/iron_pair_data.cljd`. CI runs it with `--check`, so the numbers on the
watch are the numbers of the circuit. The circuits are drawn in the
[script](../lab/iron-pair/iron_pair.py).

## Follow the trail

- [The first time on a wrist](journal/2026-12-29T0036-first-quantum-on-the-wrist.md): how two agents and a person got it there.
- [Looking sideways](looking-sideways.md): why the two pairs differ in the last column.
- [One qubit for each iron](one-qubit-per-iron.md): where the idea comes from, FeMoco.
- [Python with uv](python-scripts-with-uv.md): why one command is enough to run it.
- [Live reload](watch-debug-live-reload.md): how to put a new number on your wrist.
