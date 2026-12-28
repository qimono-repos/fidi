# One qubit for each iron

FeMoco, the iron and molybdenum cluster that bacteria use to turn air into fertilizer,
has seven iron atoms. Each one behaves like a small magnet, and neighbours prefer to
point in opposite ways. Our toy model keeps two of them and gives each one a qubit: up
is 0, down is 1.

The energy is S1.S2, lowest when the two spins are opposite.

## What the simplification leaves out

A real iron here carries several unpaired electrons, so one qubit is a strong
simplification. [A study on Google's Sycamore processor](https://arxiv.org/pdf/2203.15291)
used the same one for iron and sulfur clusters. Why such pairs are hard to describe:
[a review](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC8908755/).

## Follow the trail

- [The Iron Pair](iron-pair.md): the two qubits, on a watch.
- [Looking sideways](looking-sideways.md): how we test that they share one state.
