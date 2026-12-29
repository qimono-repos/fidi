# Post-quantum signatures

A signature answers "is it really you, and is this what you wrote?". The private key signs, and
anybody can check with the public one. [Key agreement](hybrid-key-agreement.md) is another job,
and one does not replace the other.

## The choices

| Signature | Rests on | Public key | Signature | State |
|---|---|---|---|---|
| Ed25519 | [elliptic curve](elliptic-curves.md) | 32 bytes | 64 bytes | falls to [Shor](shors-algorithm.md) |
| **ML-DSA-65** | lattices, like [ML-KEM](ml-kem.md) | 1952 bytes | 3309 bytes | [FIPS 204](https://csrc.nist.gov/pubs/fips/204/final), 2024 |
| SLH-DSA | hash functions only | 32 to 64 bytes | 7,856 bytes or more | [FIPS 205](https://csrc.nist.gov/pubs/fips/205/final), 2024 |

## What FIDI does

Our releases are signed with ML-DSA-65 and Ed25519 together. The signature counts only if both
are right, so the ML-DSA half carries the security ([key policy](key-policy.md)).

## Why it feels less urgent, and is not

Nobody can record a signature today and forge it in the past. The danger starts when the
quantum computer exists. But keys that are built into devices and release processes live for
many years, and changing them takes years too.

The web is not there yet: the certificates of public servers are still classical. That is why
`pq-probe` reports the server's signature and does not judge it.

## Follow the trail

- [Attestations](attestation.md): what we sign, and why.
- [NIST](nist-standards.md): who decides which ones count.
