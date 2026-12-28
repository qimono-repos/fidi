# The Iron Pair: a Qiskit result on a watch

FeMoco, the iron and molybdenum cluster that bacteria use to turn air into
fertilizer, has seven iron atoms. Each one behaves like a small magnet, and
neighbours prefer to point in opposite ways. This is the smallest version of that
disagreement: two spins, two qubits.

**It is a toy inspired by FeMoco, not a simulation of FeMoco.** The circuit runs on a
simulator on your computer. The watch shows the result; it does not run the circuit.

## What you see

Tap the greeting in `baza`, then tap to go on.

| Pair | Looking up | Looking sideways |
|---|---|---|
| Quantum, the lowest energy state | 100% opposite | **100% opposite** |
| Ordinary, one up and one down | 100% opposite | 48% opposite, a coin toss |

Looking sideways means a Hadamard on both qubits before measuring. The ordinary pair
only agreed on up and down. The quantum pair, (|01> - |10>) / sqrt(2), has no direction of
its own: it only has the agreement to disagree, whichever way you look.

The minus sign is the relative phase. With a plus instead, looking sideways gives 0%.

## Run it

```sh
uv run --with qiskit==2.6.3 python lab/iron-pair/iron_pair.py
```

It checks that the circuit prepares the lowest energy state of S1.S2, then writes
`baza/src/qimono/iron_pair_data.cljd`. Compile and reload as in
[live reload](../../wiki/watch-debug-live-reload.md). No server and no network.

CI runs it with `--check`, so the numbers on the watch are the numbers of the circuit.

## Why one qubit for each iron

A real iron here carries several unpaired electrons, so one qubit is a strong
simplification. [A study on Google's Sycamore processor](https://arxiv.org/pdf/2203.15291)
used the same one for iron and sulfur clusters.
[Why such pairs are hard to describe](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC8908755/).
