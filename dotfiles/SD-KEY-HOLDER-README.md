# SD key holder: the Qimono (TM) release key in the Guix lobby

New task for the Guix lobby ([`GUIX-OS-AS-LOBBY.md`](GUIX-OS-AS-LOBBY.md)):
it becomes the only place where the Qimono (TM) release secret key is ever
used. This file describes the **key holder** role. The cryptographic policy
itself lives in the FIDI repository: `qimono-repos/fidi`,
`docs/key-policy.md` (ceremony, signing) and `docs/threat-model-qday.md`
(why).

Added 2026-12-09 (Paramaribo, UTC-3).

## Why the lobby

FIDI's promise is "only releases signed by this key can be built". Whoever
holds the secret key can sign anything, so it must never touch a machine that
is online, runs a browser IDE or hosts services (that rules out the VPS).

FIDI plays the **Q-day game**: assume a quantum computer exists today and every
classical TLS or SSH session has already been recorded and decrypted. In that
game anything that ever crossed a network is known. A key that only lives on an
SD card and is only used in an offline lobby has never crossed a network.

## The role: key holder

The key holder is the person who physically owns the two key cards and runs
the lobby ceremonies. Today: Albert Gruning. Duties:

| Duty | When |
|---|---|
| Keep card A (working) and card B (backup) in two different places | always |
| Boot the lobby with networking off for every key operation | every ceremony |
| Generate the key once, write the fingerprint on paper | first ceremony |
| Sign release tarballs brought in on a transfer stick, carry out only the `.sig` | every release |
| Check both cards still mount and match each other | every 3 months |
| Hold the revocation certificate (card B and paper) and publish it on compromise | on loss or compromise |
| Hand over: give both cards, the passphrase and the paper copy in person | when the role changes |

The key holder never: copies the secret key to any other device, types the
card passphrase on a networked machine, plugs the key cards into the VPS or a
daily laptop, or sends anything about the key over chat or email.

## Hardware checklist

Our own logs show why this matters: [`SD-CARD-TEST.md`](SD-CARD-TEST.md) found
a counterfeit card whose real flash was far smaller than its label, and data
in the phantom region was silently lost. A key lost that way is gone.

- [ ] Two new cards from a reputable seller (small is fine, 8 to 32 GB).
- [ ] Step 0 below passes on both (`Test-KeyCard.ps1`, `test-key-card.sh`, or
      `f3probe --destructive --time-ops /dev/sdX` on Linux).
- [ ] Both formatted LUKS2 (`cryptsetup luksFormat --type luks2`; defaults give
      AES-256 XTS and argon2id, symmetric crypto that survives the Q-day game).
- [ ] Filesystem labels `QIMONO-KEY-A` and `QIMONO-KEY-B`.
- [ ] A transfer stick, separate from the key cards, for tarballs in and signatures out.
- [ ] Paper: fingerprint and revocation certificate, stored with card B.

## Step 0: test the new cards (any fleet machine, no key involved)

This is the only part that may run on a normal, networked machine, because it
touches no key material: it only proves the cards are genuine. Insert the new,
empty card and run, from a clone of this repository:

| Machine | Command |
|---|---|
| Windows (Yoga) | `.\scripts\key-holder\Test-KeyCard.ps1 -DriveLetter E`, eject and reinsert, then `-Verify`, then `-Cleanup` |
| macOS (MacBook, Mac mini) or Linux | `bash scripts/key-holder/test-key-card.sh write /Volumes/CARD`, eject and reinsert, then `verify`, then `cleanup` (needs `brew install f3` or `apt install f3`) |

Both fill the card with test data and read it back after a re-insert (so the
read comes from the card, not from the cache). Any lost or corrupted data
rejects the card. Do not format the card with LUKS or put anything else on it
from these machines; that happens in the lobby.

## Lobby preparation (to do)

The lobby's `config.scm` in [`lobby-files/`](lobby-files/) needs, before the
first ceremony:

- the FIDI channel (`qimono-guix-channel`, `https://github.com/qimono-repos/fidi.git`, branch `trunk`);
- `sequoia-sq-pqc` from that channel (sq with the OpenSSL backend; FIDI phase P1),
  `cryptsetup`, `f3`;
- no network service started by default; the ceremony happens with the cable
  unplugged and Wi-Fi off.

Fail fast: if `sq version` in the lobby does not report the OpenSSL backend,
stop. Do not generate or use the key with a `sq` that cannot do ML-DSA.

## Ceremony in one screen

Full commands: FIDI `docs/key-policy.md` (generation) and `docs/release.md`
(signing). Outline:

1. Boot the lobby, network off, `sq version` shows OpenSSL.
2. `cryptsetup open` card A, mount it, use `sq --home <card>/sq`.
3. Generate once: ML-DSA-65+Ed25519 (`--profile rfc9580 --cipher-suite mldsa65-ed25519`).
4. Export only the public certificate to the transfer stick; write the
   fingerprint on paper.
5. For releases: copy the tarball in, `sq sign` a detached signature, copy the
   `.sig` out.
6. Unmount, `cryptsetup close`, cards back to their places.

## Trust anchor

In the Q-day game every website can be impersonated, so the fingerprint on
paper (and on card B) is the anchor. www.qimono.online and the FIDI README
carry convenience copies so people can notice tampering.
