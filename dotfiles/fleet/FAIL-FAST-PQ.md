# Fleet: fail-fast post-quantum

Added 2026-12-09 (Paramaribo, UTC-3). This is the step after
[`SSH-POST-QUANTUM.md`](SSH-POST-QUANTUM.md).

`SSH-POST-QUANTUM.md` makes every client **prefer** `mlkem768x25519-sha256`.
That still allows a classical fallback. Qimono (TM) now plays the **Q-day game**
(design basis of `qimono-repos/fidi`, `docs/threat-model-qday.md`): assume a
quantum computer exists today and every classical session has already been
recorded. Under that game a fallback is a hole, so the rule is:

**Fail fast, never fall back.** A client or server that cannot do post-quantum
key exchange is refused. No classical group or algorithm is offered "just in
case".

## What is ready today, and what is not

| Layer | Post-quantum today? | Fail-fast setting |
|---|---|---|
| SSH key exchange | yes, OpenSSH 10 default (`mlkem768x25519-sha256`) | allow only that algorithm |
| SSH host and user authentication | **no**: released OpenSSH has no ML-DSA keys yet (IETF drafts for ML-DSA and ML-DSA composite SSH signatures exist in 2026) | put sshd behind a post-quantum authenticated tunnel |
| HTTPS key exchange (nginx, OpenSSL 3.5+ on Ubuntu 26.10) | yes, `X25519MLKEM768` | offer only that group |
| HTTPS server certificates | **no**: browsers accept only classical certificates | never trust content because it came over HTTPS; verify ML-DSA signatures on the content (FIDI) |

Why the authentication rows matter in the game: an attacker with a quantum
computer derives an Ed25519 or RSA private key from its public key. GitHub
publishes every user's SSH public keys, and the VPS host key is shown on every
connection. Post-quantum key exchange alone protects recorded sessions, but an
active attacker can still impersonate the server or the user.

## Files (templates, not applied by any script)

Templates live in [`pq-only/`](pq-only/). Applying them is a deliberate,
per-host step, because they lock out every client that is not post-quantum.

### SSH server (VPS)

`pq-only/sshd_config.d/10-qimono-pq-only.conf` goes to
`/etc/ssh/sshd_config.d/`. Then:

```sh
sshd -t && systemctl reload ssh
```

Before reloading, every client that must keep access passes the acceptance
test in `SSH-POST-QUANTUM.md` (the Windows Yogas run OpenSSH 10.4). Keep the
provider web console open as the out-of-band way back in.

Note for the VPS: `vps-ubuntu/UBUNTU-26.10-UPGRADE.md` added an anti-lockout
drop-in with `PermitRootLogin yes` and `PasswordAuthentication yes`. In the
game, a root password typed into an SSH session whose host authentication is
classical can be captured by an impersonated server. Replace password root
login as soon as the tunnel below exists.

### SSH clients (every fleet machine)

`pq-only/ssh_config.d/10-qimono-pq-only.conf`: Linux and macOS
`/etc/ssh/ssh_config.d/` (or include it from `~/.ssh/config`); Windows
`C:\ProgramData\ssh\ssh_config` (OpenSSH 10.4 from `install-openssh-pqc.ps1`).

### nginx (when qimono.online is served from the VPS)

`pq-only/nginx/qimono-pq-only.conf`, included in each TLS `server` block.

## Post-quantum authenticated admin access (next step)

Until OpenSSH ships ML-DSA keys, admin SSH should only be reachable inside a
tunnel whose authentication is post-quantum:

- **WireGuard plus Rosenpass.** Rosenpass runs next to WireGuard, authenticates
  both peers with post-quantum keys (Classic McEliece) and hands WireGuard a
  fresh pre-shared key every two minutes. WireGuard's own classical handshake
  then no longer decides security.
- `sshd` listens only on the WireGuard address (`ListenAddress 10.x.y.1`);
  port 22 closed on the public interface.
- Bootstrap honestly: the Rosenpass public keys must be exchanged over a
  channel the attacker cannot impersonate. With a remote VPS there is no
  perfect one; compare the key's SHA-256 over two independent paths (provider
  console and SSH) so an attacker would have to impersonate both.
- First check: `apt show rosenpass` on Ubuntu 26.10 and `guix show rosenpass`.

## Git on every machine

`scripts/git-pq/` (PowerShell and bash): Git 2.56.1+, OpenSSH 10+, SSH pinned to
`mlkem768x25519-sha256`, HTTPS/HTTP/git:// transports disabled, live proof
against github.com. See `scripts/git-pq/README.md`.

## Automated check on the VPS

`vps-ubuntu/scripts/check-pq-fail-fast.sh` runs every test below (OpenSSL
version, nginx pins, live TLS handshakes where classical groups must FAIL, sshd
key exchange, classical client refused) and exits 1 on any failure:

```sh
sudo bash vps-ubuntu/scripts/check-pq-fail-fast.sh --host qimono.online
```

## Acceptance tests (negative tests included)

Fail fast means testing that the classical path **fails**:

```sh
# SSH: a classical-only client must be refused
ssh -o KexAlgorithms=curve25519-sha256 -o BatchMode=yes vps true   # expect: no matching key exchange method
ssh -G vps | grep '^kexalgorithms '                                 # expect: mlkem768x25519-sha256 only

# HTTPS: classical group refused, PQ group accepted
openssl s_client -connect qimono.online:443 -groups X25519 </dev/null         # expect: handshake failure
openssl s_client -connect qimono.online:443 -groups X25519MLKEM768 </dev/null # expect: connected, TLSv1.3
```

Record the output in the machine pack, as `SSH-POST-QUANTUM.md` asks.

## The harvest: what to rotate

In the game, these are already known to the attacker. Rotate them over a
post-quantum channel only (after the fail-fast settings are active):

- passwords typed in any SSH session made with the old Windows inbox client
  (OpenSSH 9.5, no post-quantum key exchange) or any other pre-OpenSSH-10 client;
- tokens and keys pasted or printed in those sessions (GitHub, Codeium, cloud
  providers, `.env` files);
- account passwords for GitHub, Namecheap and Hostinger.
