# Key policy: the Qimono (TM) release key

Decision (2026-12-09): the release secret key lives on a **local, encrypted SD
card** and is only used inside the **Guix lobby** (the portable Guix System
described in the `qimono-repos/dotfiles` repository, `GUIX-OS-AS-LOBBY.md`),
with networking off. The VPS never holds secret key material; it only serves
the public certificate.

Role and day-to-day duties of the key holder: `qimono-repos/dotfiles`,
`SD-KEY-HOLDER-README.md`.

## Why offline

The whole FIDI claim is "only releases signed by this key build". Whoever holds
the secret key can sign anything, so the key must not live on a machine that
is online, runs a browser IDE, or hosts services. An SD card used only in an
offline boot environment shrinks the attack surface to physical access.

## The key

- Algorithm: ML-DSA-65+Ed25519 composite (RFC 9980), OpenPGP v6 (`--profile rfc9580`).
  A composite signature verifies only if **both** halves verify, so a quantum
  attacker who can forge the Ed25519 half still cannot forge the signature:
  the ML-DSA half carries the security.
- User ID: `Qimono (TM) release key <release@qimono.online>` (proposal).
- Purpose: signing release tarballs only. Git commit signing and the Guix
  channel introduction use a separate classical key (Guix cannot authenticate
  post-quantum commit signatures yet).
- Tool: `sq` (Sequoia) built with the OpenSSL backend, OpenSSL 3.5 or later
  (`sequoia-sq-pqc` from this channel once P1 lands). Check with `sq version`.

## Hardware: two genuine SD cards

The dotfiles repository records counterfeit cards (`SD-CARD-TEST.md`: a card
reporting 58.6 GiB with far less real flash, whose ext4 journal landed in the
phantom region). A counterfeit card can silently lose the key. Therefore:

1. Buy two cards from a reputable seller; run `f3probe --destructive` on both
   before use and keep only cards whose real size matches the label.
2. Card A (`QIMONO-KEY-A`) is the working copy, card B (`QIMONO-KEY-B`) the
   backup, stored in a different place.
3. Both cards: LUKS2 encryption (`cryptsetup luksFormat`, default
   aes-xts-plain64 with a 512-bit key, i.e. AES-256: symmetric, so it survives
   the Q-day game), argon2id passphrase hashing, ext4 inside,
   mounted by label, never auto-mounted on a daily machine.
4. The revocation certificate goes on both cards and on paper.

## Ceremony (generate once)

Run inside the Guix lobby, cable unplugged and Wi-Fi off. Commands follow sq
1.4; check `sq key generate --help` on the installed version before running.

```sh
sudo cryptsetup open /dev/disk/by-label/QIMONO-KEY-A qimono-key
sudo mount /dev/mapper/qimono-key /mnt/qimono-key
export SQ_HOME=/mnt/qimono-key/sq            # all sq state stays on the card
sq --home "$SQ_HOME" key generate --own-key --profile rfc9580 \
   --cipher-suite mldsa65-ed25519 \
   --name "Qimono (TM) release key" --email release@qimono.online
sq --home "$SQ_HOME" key list                # note the fingerprint
sq --home "$SQ_HOME" cert export --cert <FINGERPRINT> > qimono-release.cert
```

Then: copy the card to card B, print the revocation certificate, copy only
`qimono-release.cert` (public) to a transfer stick, unmount and close LUKS.

Write the fingerprint **on paper** and on card B: under the Q-day game
(`threat-model-qday.md`, rule Q5) the paper copy is the trust anchor, because
any website can be impersonated.

On the networked machine: put the certificate in `keys/qimono-release.cert`,
run `guile scripts/embed-certificate.scm`, publish the fingerprint in
`keys/README.md` and on `https://www.qimono.online/fidi/` (convenience copies,
not anchors), upload the certificate as
`https://www.qimono.online/fidi/keyring.pgp`.

## Signing a release

See `docs/release.md`. Only the release tarball travels into the lobby on a
transfer stick, and only the `.sig` file travels back out.

## Lobby configuration (proposal for the dotfiles repository)

Add to the lobby's `config.scm`: the `qimono-guix-channel`, `sequoia-sq-pqc`,
`cryptsetup`, and no network services enabled by default. Tracked as a
follow-up in `qimono-repos/dotfiles`, not changed from here.

## Rotation and compromise

- Planned rotation: every two years, or when ML-DSA guidance changes. New key,
  new certificate embedded, old certificate kept in the channel for old releases.
- Compromise or loss: publish the revocation certificate on qimono.online and
  in this repository, remove the certificate from `(fidi packages keyring)`,
  re-sign current releases with a new key.
