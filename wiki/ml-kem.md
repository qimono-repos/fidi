# ML-KEM

ML-KEM is the post-quantum way to agree on a key, standardized by [NIST](nist-standards.md) as
[FIPS 203](https://csrc.nist.gov/pubs/fips/203/final) in August 2024. It was called Kyber
before. In our code it is `MLKEM768`.

## The idea: equations with small mistakes

Hide two numbers, `s1` and `s2`. Give hints modulo 17:

```text
2 s1 + 7 s2  is about  8
4 s1 + 9 s2  is about  5
6 s1 + 1 s2  is about  6
```

Without the word "about", school algebra finds them. Here each hint may be wrong by one, and
that small error spoils the algebra. (The answer is 3 and 5: the exact results are 7, 6 and 6.)

With hundreds of numbers in place of two, no fast method is known, on a classical or on a
quantum computer. This is the **learning with errors** problem, and it belongs to the
mathematics of lattices.

## What the name says

- **ML**: module lattice, the structure that keeps the keys small.
- **KEM**: key encapsulation mechanism. One side sends a public key, the other answers with a
  secret locked inside a ciphertext.
- **768**: the size, 3 blocks of 256 numbers. It is the middle one of 512, 768 and 1024.

```text
client                                     server
  makes a key pair
  |------- public key, 1184 bytes --------->|
  |                                         |  invents a secret, locks it
  |<------ ciphertext, 1088 bytes ----------|
  opens it: same secret, 32 bytes            has it too
```

## The price

About 1 KB each way, where [X25519](elliptic-curves.md) needs 32 bytes. The computing is fast.

## How sure are we

It is young: a problem studied since 2005, a standard since 2024. In November 2026 Anthropic
published research on quantum attacks against lattice problems. NIST reviewed it and on
2026-12-03 said that it
[remains confident](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security)
in its post-quantum standards. No proof says that ML-KEM can never be broken, and that is one
reason for the [hybrid](hybrid-key-agreement.md).

## Follow the trail

- [Hybrid key agreement](hybrid-key-agreement.md): ML-KEM with a partner.
- [Post-quantum signatures](post-quantum-signatures.md): ML-DSA, a cousin with another job.
