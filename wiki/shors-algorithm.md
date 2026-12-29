# Shor's algorithm

Shor's algorithm (Peter Shor, 1994) finds how often a pattern repeats. That sounds harmless,
and it opens [RSA](rsa.md) and [elliptic curves](elliptic-curves.md), because both hide their
secret in a repeating pattern.

## See it with 15

To split 15, pick 7 and look at its powers modulo 15:

```text
7^1 = 7    7^2 = 4    7^3 = 13    7^4 = 1    and it starts again: period 4

gcd(7^2 - 1, 15) = gcd(48, 15) = 3
gcd(7^2 + 1, 15) = gcd(50, 15) = 5
```

The period gives the factors. For 15 a person can do it. For 2048 bits, finding the period is
the part no classical computer can do in useful time.

## What the quantum part does

It puts all the exponents in superposition, computes the powers once, and lets them interfere
with a quantum Fourier transform. Wrong periods cancel, the right one stays. Trying all the
answers and reading them all is **not** what happens: a measurement gives one result.

It is the same move as in [Looking sideways](looking-sideways.md): information that sits in the
phase becomes something you can read.

## What it does not break

- **AES and SHA-256.** They have no hidden period. Another algorithm, Grover's, speeds up
  guessing, and 256-bit keys leave enough margin.
- **[ML-KEM](ml-kem.md).** Nobody has found a pattern there that Shor's method can use.

## How close is it

Nobody has broken a real key this way. The estimates of what it takes keep falling:

| Estimate for RSA-2048 | Physical qubits | Time |
|---|---|---|
| Gidney and Ekera, 2019 | 20 million | 8 hours |
| [Gidney, 2025](https://arxiv.org/abs/2505.15917) | under 1 million | under a week |
| [Alice & Bob, 2026](https://arxiv.org/abs/2610.37839), with their own kind of qubit | 22,593 | 3.14 days |

Each row assumes different hardware, so they do not compare one to one. The direction is clear.
And an attacker can record today and open later, so what counts is the day the data was sent
([harvest now, decrypt later](https://github.com/qimono-repos/fundamento/blob/trunk/wiki/concepts/harvest-now-decrypt-later.md)).

## Follow the trail

- [Threat model](threat-model-qday.md): we play as if this computer already exists.
- [ML-KEM](ml-kem.md): the way out.
