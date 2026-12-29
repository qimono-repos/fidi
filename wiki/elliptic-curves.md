# Elliptic curves

An elliptic curve is a set of points with a rule to add two of them. Add a point `G` to itself
`k` times and you land on a point `P`. Going from `k` to `P` is fast. Going back from `P` to `k`
is too slow to be useful: that is the **discrete logarithm problem**. `k` is the private key,
`P` the public one.

The gain over [RSA](rsa.md) is size: 32 bytes for a key where RSA needs 256 or more.

## What 25519 means

If 25519 reminds you of an SSH key, you are right, and it is only half of the story. The name
is a number: the curve works with arithmetic modulo the prime 2^255 - 19. Two tools use it:

| Name | Job | Where you met it |
|---|---|---|
| **Ed25519** | signature | the SSH key in `~/.ssh/id_ed25519` |
| **X25519** | key agreement | the start of almost every HTTPS connection |

So `X25519MLKEM768` in our code has nothing to do with your SSH key. It is the agreement on a
secret for one connection.

## Why we do not trust it alone

[Shor's algorithm](shors-algorithm.md) solves the discrete logarithm too. By published
estimates a 256-bit curve needs **fewer** quantum resources than RSA-2048
([under 500,000 physical qubits](https://arxiv.org/abs/2603.28846), Google, 2026): the smaller
key is the easier target.

## Follow the trail

- [Public and private keys](public-and-private-keys.md): Diffie-Hellman with small numbers.
- [Hybrid key agreement](hybrid-key-agreement.md): why X25519 is still in our offer.
