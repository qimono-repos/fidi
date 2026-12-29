# RSA

RSA (Rivest, Shamir and Adleman, 1977) rests on one fact: multiplying two primes is easy,
and finding them again from the product is hard.

## See it with small numbers

```text
primes          61 and 53          keep them secret
public key      n = 61 x 53 = 3233, e = 17
private key     d = 2753           needs 61 and 53 to compute

lock    65^17   mod 3233 = 2790
open  2790^2753 mod 3233 = 65
```

Whoever splits 3233 into 61 and 53 can compute `d`. For 3233 that takes a second. A real `n`
has 2048 bits, about 617 digits.

## What it is used for

Signatures and certificates, mostly. TLS 1.3 no longer uses RSA to agree on a key, only to
prove who the server is.

## Why we do not trust it alone

Splitting `n` is exactly what [Shor's algorithm](shors-algorithm.md) does. A longer key only
buys a little time, because the work of the quantum computer grows slowly with the length.

## Follow the trail

- [Elliptic curves](elliptic-curves.md): what replaced RSA in most new systems.
- [Post-quantum signatures](post-quantum-signatures.md): what replaces both.
