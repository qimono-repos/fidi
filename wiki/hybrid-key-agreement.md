# Hybrid key agreement

`X25519MLKEM768` runs two key agreements in the same handshake,
[X25519](elliptic-curves.md) and [ML-KEM-768](ml-kem.md), and mixes both secrets into one key.
An attacker has to break **both**.

![Two doors, one lock: X25519 and ML-KEM each give half of the key](../assets/compositions/hybrid-key-agreement.svg)

| If this breaks | The hybrid | Because |
|---|---|---|
| X25519, by a [quantum computer](shors-algorithm.md) | holds | ML-KEM is still closed |
| ML-KEM, by new mathematics | holds against today's computers | X25519 is still closed |
| both | falls | there is nothing left |

It is defined for TLS 1.3 in [RFC 10024](https://www.rfc-editor.org/info/rfc10024/) (August
2026). The client sends 1216 bytes (1184 + 32) and the server 1120 (1088 + 32).

## Our rule

A hybrid is fine because its post-quantum half is enough alone. That is the test in the
[threat model](threat-model-qday.md): take the classical half away, and it must still stand.

A **fallback** is something else. It offers the new way and accepts the old one alone when the
server prefers it. The connection works, and nobody notices that it can be opened later. So
`pq-probe` never puts a classical group in its offer.

| | The server can choose | Our verdict |
|---|---|---|
| Hybrid | only both together | yes |
| Pure | only ML-KEM | yes |
| Fallback | the old way alone | never |

## Follow the trail

- [Post-quantum map](post-quantum-map.md): the verdicts of `pq-probe`.
- [Pure mode](proposals/pq-only-handshake-lab.md): the lab that tries ML-KEM alone.
