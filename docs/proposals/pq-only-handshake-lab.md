# Proposal: the post-quantum-only handshake lab

Status: proposed (2026-12-11, Paramaribo time, UTC-3). Owner: Albert Gruning.

## Idea

In a TLS 1.3 handshake the client offers lists and the server picks. If every
list on both sides contains only post-quantum options, the whole handshake is
post-quantum. Qimono (TM) already enforces this on the server side for key
exchange (qimono.online: nginx and sshd accept `X25519MLKEM768` /
`mlkem768x25519-sha256` only). This lab takes the idea to the client side and
to authentication, measures how much of the internet survives it, and turns
the result into a public, repeatable demo: the **post-quantum whitelist**.

## Two lists, not one

| Negotiated | Client extension | Post-quantum option | Public web today |
|---|---|---|---|
| Key exchange (secrecy) | `supported_groups`, `key_share` | `X25519MLKEM768` | widely deployed (Cloudflare, Google, AWS, GitHub SSH, ...) |
| Authentication (identity) | `signature_algorithms` | `mldsa44/65/87` (draft-ietf-tls-mldsa) | none: no public CA issues ML-DSA certificates |

Let's Encrypt plans Merkle Tree Certificates (staging late 2026, production
2027). Until then a fully post-quantum handshake is only possible with a
private CA, inside the fleet.

## Levels

**Level A: servers accept only PQ key exchange.** Done on the VPS
(2026-12-11). Fleet rollout: `qimono-repos/dotfiles`,
`fleet/pq-only/` templates, `vps-ubuntu/scripts/setup-nginx-pq.sh`,
`scripts/ssh-pq/install-openssh-pqc.sh --server`, verified with
`check-pq-fail-fast.sh`.

**Level B: clients offer only PQ key exchange.** Per TLS library, because
there is no single switch for a whole machine:

| Library | Who uses it | PQ-only setting |
|---|---|---|
| OpenSSL 3.5+ | curl (most builds), Python, git over HTTPS, nginx | `openssl.cnf`: `[system_default_sect]` `MinProtocol = TLSv1.3`, `Groups = X25519MLKEM768` |
| GnuTLS 3.8.9+ | Guix curl, some GNOME apps | system priority string (`/etc/gnutls/config`), to be tested |
| NSS | Firefox | `mlkem768x25519` is on by default; a PQ-only restriction still has to be found and verified |
| Go, rustls, Java | their own TLS | per program, to be inventoried |
| Windows Schannel | Edge, most Windows apps | not possible yet (no ML-KEM at the Schannel level) |

Consequence: on a Level B machine, every host without ML-KEM stops working.
That is the experiment, not a bug, so Level B never goes on a daily machine.

**Level C: fully post-quantum handshake inside the fleet.** Qimono PQ root
CA with ML-DSA-65 (OpenSSL 3.5), generated in the offline Guix lobby, key on
the LUKS SD cards (same ceremony as the FIDI release key). An ML-DSA-65 leaf
certificate for an internal name (for example `lab.qimono.online`). Fleet
clients trust that CA for that name only. Result: `X25519MLKEM768` plus
`mldsa65` on both sides. Open question: can one nginx serve the Let's Encrypt
ECDSA certificate to browsers and the ML-DSA one to fleet clients by
`signature_algorithms`? To test before relying on it.

## Where the PQ-only client runs

1. **One experiment machine** (Omarchy on Guix from 2027-01-01 is a natural
   fit) with Level B system-wide.
2. **A quantum-safe workspace on every fleet machine**: a container whose
   only TLS configuration is PQ-only. Guix makes this reproducible:
   `guix shell --container` (or `guix system container`) with a PQ-only
   `openssl.cnf` and a pinned Guix commit; Podman can run the same image via
   `guix pack -f docker`. The workspace is the demo: "inside this box nothing
   classical gets out."
3. **Windows through WSL2.** WSL2 runs a real Linux kernel and its own
   userland, so OpenSSL inside WSL does the handshake end to end; Windows
   Schannel is not involved (Windows only routes the packets). WSLg runs Linux
   GUI apps, including Firefox, on the Windows desktop. So a Windows machine
   can host a two-sided post-quantum handshake inside WSL: yes for OpenSSL
   tools (Level B config works there), and for Firefox only as far as NSS can
   be restricted (Level B table). Caveat: a classical program on the Windows
   side next to it is still classical; the guarantee covers the WSL workspace.

Enforcement caveat for all three: library settings bind programs that use
that library. A program that ships its own TLS stack ignores them. Network
level enforcement (refusing non-PQ handshakes on the wire) would need a
TLS-aware firewall and is out of scope for the first iteration; the probe
below measures instead of enforcing.

## The deliverable: the post-quantum whitelist

`scripts/pq-probe.scm` (Guile, per policy P1) probes a list of hosts
(`lab/pq-probe-hosts.txt`) with an OpenSSL 3.5 client that offers only
`X25519MLKEM768`, and writes:

- `pq-probe.csv`: host, status (`pq`, `classical`, `down`), group,
  certificate signature type, timestamp;
- `pq-whitelist.md`: "N of M hosts (X%) completed a post-quantum-only
  handshake", the whitelist, the refusals.

CI runs it on every push and every Monday (`pq-whitelist` job, artifact
`pq-whitelist`, also shown in the run summary). Weekly runs give a time series:
how fast the internet moves toward post-quantum, measured by Qimono (TM).

Demo story for LinkedIn and recruiters: the lab refuses anything classical,
here is the list of who passes, here is the trend, and here is our own
server passing on both halves once Level C lands.

## Phases

| Phase | What | Done when |
|---|---|---|
| L0 | probe + whitelist in CI | first weekly artifact published |
| L1 | Level B in a Guix container on one machine | container config in the channel, probe passes from inside |
| L2 | WSL2 workspace on the Windows Yogas | same probe passes inside WSL |
| L3 | Qimono PQ CA (lobby ceremony) and `lab.qimono.online` with ML-DSA-65 | `openssl s_client` shows `X25519MLKEM768` and `mldsa65` |
| L4 | public write-up (The Quantum Chapter) with the whitelist trend | published as the Qimono (TM) page |

## Open questions

- Firefox (NSS): a supported way to restrict groups to ML-KEM only?
- nginx dual certificate (ECDSA + ML-DSA) selection.
- Should the probe also record HelloRetryRequest and which classical group a
  refusing host would have picked (a second, classical probe)?
- Host list curation: who decides what goes on it, and should clients and
  recruiters be able to suggest hosts?
