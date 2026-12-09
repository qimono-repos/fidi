# Releasing a suite member

Example: ARANGXU 0.1.0. FIDI itself works the same with the whole repository
(`git archive --prefix=fidi-0.1.0/ fidi-v0.1.0`).

1. **Freeze.** Version in `arangxu/src/arangxu/__init__.py`, tests green:
   `cd arangxu && python3 -m unittest discover -s tests`.
2. **Tag.** `git tag -s arangxu-v0.1.0 && git push origin arangxu-v0.1.0`
   (classical commit key).
3. **Tarball** (reproducible, from the tag, only the `arangxu/` subtree):
   ```sh
   git archive --format=tar --prefix=arangxu-0.1.0/ arangxu-v0.1.0:arangxu \
     | gzip -n > arangxu-0.1.0.tar.gz
   ```
4. **Sign offline** in the Guix lobby (`docs/key-policy.md`). Check
   `sq sign --help` on the installed version first:
   ```sh
   sq --home "$SQ_HOME" sign --signer <FINGERPRINT> \
      --signature-file arangxu-0.1.0.tar.gz.sig arangxu-0.1.0.tar.gz
   ```
5. **Verify outside the lobby** before publishing:
   `sq verify --signer-file keys/qimono-release.cert --signature-file arangxu-0.1.0.tar.gz.sig arangxu-0.1.0.tar.gz`
6. **Publish** both files on the GitHub release `arangxu-v0.1.0` of
   `qimono-repos/fidi`.
7. **Pin hashes.** `guix hash arangxu-0.1.0.tar.gz` and
   `guix hash arangxu-0.1.0.tar.gz.sig`; put both in
   `.guix/modules/fidi/packages/arangxu.scm`, commit, push.
8. **Prove it.** `guix pull` then `guix build --no-substitutes python-arangxu` must succeed and
   `fidi check` must list ARANGXU as `pass`.
9. **Tamper test** (once per release process change): build with a modified
   tarball (`guix build --with-source=...` or a local edited copy); it must fail
   in the verification derivation.
