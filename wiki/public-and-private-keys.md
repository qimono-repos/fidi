# Public and private keys

In **symmetric** cryptography both sides use the same key, like two copies of a house key.
It is fast and strong, and it leaves one problem: how do you hand over the copy?

**Asymmetric** cryptography solves it with a pair of keys. The public one you show to
everybody. The private one never leaves you. They are joined by mathematics that is easy in
one direction and, as far as we know, too slow in the other.

## Two jobs

| Job | What happens | Examples |
|---|---|---|
| Key agreement | two sides end up with the same secret, and a listener does not | X25519, ML-KEM |
| Signature | the private key signs, and anybody can check with the public one | RSA, Ed25519, ML-DSA |

## See it with small numbers

Diffie-Hellman key agreement, in the open, with 23 and 5 known to everybody:

```text
Ana picks 6 and keeps it              Beto picks 15 and keeps it
5^6  mod 23 = 8    ---- 8 ---->
                   <--- 19 ----       5^15 mod 23 = 19
19^6 mod 23 = 2                       8^15 mod 23 = 2
```

Both have 2. A listener saw 23, 5, 8 and 19, and needs the 6 or the 15. Here you can try them
all. With real sizes nobody can, without a [quantum computer](shors-algorithm.md).

In practice the two kinds work together: asymmetric to agree on a secret, then symmetric
(AES) for the data, because it is much faster.

## Follow the trail

- [RSA](rsa.md): the easy direction is multiplying two primes.
- [Elliptic curves](elliptic-curves.md): this same Diffie-Hellman, with points instead of powers.
- [Post-quantum map](post-quantum-map.md): where each one appears in our code.
