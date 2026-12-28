# Looking sideways

A qubit is normally measured by asking "up or down?". To ask "left or right?", turn it
first with a Hadamard gate, then measure as usual:

```
q: ---[H]---[M]
```

## Why it matters

Looking up shows only the probabilities. The relative phase, the sign between the parts
of a state, stays hidden. Looking sideways makes it visible.

Two pairs, identical when you look up:

| State | Opposite, looking up | Opposite, looking sideways |
|---|---|---|
| (\|01> - \|10>) / sqrt(2) | 100% | 100% |
| (\|01> + \|10>) / sqrt(2) | 100% | 0% |

One sign changes, and the answer goes from always to never. With the minus, the
Hadamards give the same state back, up to a global sign: it looks the same from every
direction.

An ordinary pair, \|01>, has no phase to reveal. Sideways, each qubit is a coin toss of
its own, so they come out opposite about half of the time.

## Follow the trail

- [The Iron Pair](iron-pair.md): this idea on a watch, with measured numbers.
- Next idea, not written yet: the Deutsch-Jozsa algorithm uses the same move, final
  Hadamards that turn a phase into an answer you can read.
