# NIST and its standards

NIST is the National Institute of Standards and Technology of the United States. It does not
invent most of the algorithms. It runs open competitions where cryptographers from all over the
world propose them and attack each other's work for years, and it writes the survivors down as
standards (**FIPS**). Many companies and other countries follow them.

## The post-quantum standards

| Standard | Name | Was called | Job | State on 2026-12-28 |
|---|---|---|---|---|
| [FIPS 203](https://csrc.nist.gov/pubs/fips/203/final) | [ML-KEM](ml-kem.md) | Kyber | key agreement | final, 2024-08-13 |
| [FIPS 204](https://csrc.nist.gov/pubs/fips/204/final) | [ML-DSA](post-quantum-signatures.md) | Dilithium | signature | final, 2024-08-13 |
| [FIPS 205](https://csrc.nist.gov/pubs/fips/205/final) | SLH-DSA | SPHINCS+ | signature | final, 2024-08-13 |
| FIPS 206 | FN-DSA | Falcon | signature | in development |
| to come | HQC | HQC | key agreement, on other mathematics than ML-KEM | chosen 2025-03-11 |

Source: [NIST's list](https://csrc.nist.gov/projects/post-quantum-cryptography/post-quantum-cryptography-standardization).

## The end date of RSA and elliptic curves

[IR 8547](https://csrc.nist.gov/pubs/ir/8547/final), final since 2026-10-27: deprecated after
**2030**, not allowed after **2035**, at every key size. On 2026-12-03 NIST announced a
["revised and more aggressive"](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security)
timeline, without dates yet. Check before you quote these years.

Those rules bind the United States government. For everybody else they are a strong signal.

## What we may say

- "FIDI uses ML-KEM and ML-DSA, the algorithms of FIPS 203 and 204." True.
- "Certified by NIST" or "FIPS validated" is a formal process for each product. FIDI has not
  gone through it.

## Follow the trail

- [Post-quantum map](post-quantum-map.md): where each standard appears in our code.
- [Threat model](threat-model-qday.md): why our own rule is stricter than 2030.
