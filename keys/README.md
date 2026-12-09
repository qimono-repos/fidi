# keys/

Public material only. This folder holds `qimono-release.cert`, the public
Qimono (TM) release certificate (ML-DSA-65+Ed25519), once the key ceremony in
`docs/key-policy.md` has happened.

- What belongs here: the armored public certificate, nothing else.
- What never belongs here: secret keys, revocation certificates, passphrases,
  test signatures.
- After changing `qimono-release.cert`, run `guile scripts/embed-certificate.scm`
  so the channel module `(fidi packages keyring)` pins the same bytes.

Fingerprint: *not generated yet*. When it exists it is published here and on
https://www.qimono.online/fidi/, two independent places.
