# The post-quantum map

Start here if you know how to program and not how to encrypt. These are the business rules
behind [`pq-probe`](../rust/pq-probe/README.md): the code decides, and these notes say why.

![Two doors, one lock: X25519 and ML-KEM each give half of the key](../assets/compositions/hybrid-key-agreement.svg)

## The story in five lines

1. Two computers that never met need a shared secret. That is **key agreement**.
2. Today's way rests on [RSA](rsa.md) or [elliptic curves](elliptic-curves.md).
3. A large quantum computer breaks both, with [Shor's algorithm](shors-algorithm.md).
4. [ML-KEM](ml-kem.md) does the same job on a different kind of mathematics.
5. We ask for both at once, a [hybrid](hybrid-key-agreement.md), or for ML-KEM alone. Never
   for the old way alone.

## From the code to the rule

| In the code | In plain words | The note |
|---|---|---|
| `Mode::Hybrid`, `X25519MLKEM768` | the new way and the old way together | [Hybrid key agreement](hybrid-key-agreement.md) |
| `Mode::Pure`, `MLKEM768` | the new way alone | [ML-KEM](ml-kem.md) |
| `Status::Pq` | the server agreed, so a recording of today stays closed | [Shor's algorithm](shors-algorithm.md) |
| `Status::Classical` | the server only knows the old way: refused | [Elliptic curves](elliptic-curves.md) |
| `signature` in the results | how the server proves who it is. Another question, still classical on the web | [Post-quantum signatures](post-quantum-signatures.md) |

## Two questions that are easy to mix

| Question | Tool | Post-quantum answer |
|---|---|---|
| Can somebody listen? | key agreement | ML-KEM |
| Is it really you? | signature | ML-DSA |

`pq-probe` judges the first one only. FIDI's release checks (`pqc-verified-origin`) are about
the second.

## Read in this order

[Public and private keys](public-and-private-keys.md), [RSA](rsa.md),
[elliptic curves](elliptic-curves.md), [Shor's algorithm](shors-algorithm.md),
[ML-KEM](ml-kem.md), [hybrid](hybrid-key-agreement.md),
[signatures](post-quantum-signatures.md), [NIST](nist-standards.md).
Then the [threat model](threat-model-qday.md): what we assume the attacker can do.
