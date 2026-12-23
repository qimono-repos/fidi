# Journal — post-quantum-only lockdown of the VPS (2026-12-11)

**Host:** `srv2031295.hstgr.cloud` (`179.236.239.149`, Ubuntu 26.10 "Stonking Stingray")
**Domain:** `qimono.online` (+ `www`)
**Operator:** Albert (`albert@qimono.vip`)
**Agent:** opencode, running on the VPS
**Run window:** ~03:31–04:00 UTC
**Outcome:** post-quantum only for everything installed and reachable.
`check-pq-fail-fast.sh` → **10 pass, 0 fail, 0 skip**.

This is the honest run log, including the parts that were **not** one-shot.

---

## TL;DR — current status

| Layer | State | Proof |
|---|---|---|
| HTTPS key exchange | **PQ-only**: TLSv1.3 + `X25519MLKEM768` | live `s_client` negotiates ML-KEM; `X25519`/`P-256` refused |
| HTTPS protocols | **TLSv1.3 only** (TLS 1.2 gone everywhere, incl. stock `nginx.conf`) | audit section 2 |
| HTTPS certificate | Let's Encrypt ECDSA, expires 2027-03-11, auto-renew | `certbot.timer` enabled |
| SSH key exchange | **PQ-only**: `mlkem768x25519-sha256` only | `sshd -T`; classical client refused |
| SSH ciphers / MACs | 256-bit only (`aes256-gcm`, `chacha20-poly1305`; `hmac-sha2-512/256-etm`) | `sshd -T` |
| OpenSSL | 3.5.9 (Guix, on PATH) and 4.0.3 (system, nginx) | audit section 1 |
| nginx | installed, enabled, serving `qimono.online` | `systemctl is-enabled nginx` |

**Not changed:** `qimono-code-server` (browser IDE) stays installed, **inactive**, disabled at boot.

---

## What was asked

Run `vps-ubuntu/scripts/setup-nginx-pq.sh --email albert@qimono.vip`. Priority is post-quantum.
Back up existing nginx/web state first; the IDE is expendable.

## Pre-run reality check

- nginx was **not installed**: no `/etc/nginx`, no `/var/www`, no listeners on 80/443/13337.
- DNS was already correct: `qimono.online` and `www` → `179.236.239.149`.
- `qimono.vip` → `194.195.126.37` (a different host), so it is out of scope.
- `openssl` on PATH is Guix **3.5.9**; `/usr/bin/openssl` is **4.0.3**; apt nginx links OpenSSL 4.0.3.
- Pre-run snapshot: `/root/pq-prerun-20261211T033101Z/`
  (sshd_config.d, code-server config + unit, dpkg selections, listeners, service status;
  its README records that nginx and `/var/www` did not exist).

## The run (and why it was not straightforward)

`setup-nginx-pq.sh --email albert@qimono.vip`:

1. OpenSSL + ML-KEM + DNS — PASS
2. install nginx + certbot — PASS (nginx built with OpenSSL 4.0.3)
3. port 80: ACME challenge + 301 only — PASS
4. Let's Encrypt certificate — PASS (expires 2027-03-11, renewal timer installed)
5. HTTPS: TLSv1.3 + `X25519MLKEM768` — PASS
6. Proof audit — **FAILED on the first pass (3 fails)**. That is where it stopped being a clean run.

Three different causes, not one:

- **Checker bug (repo):** `check-pq-fail-fast.sh` parsed `sshd -T` with a lowercase
  `kexalgorithms` awk pattern, but sshd prints `KexAlgorithms`. It silently reported
  "could not read sshd -T" instead of the real finding. Fixed with
  `tolower($1)=="kexalgorithms"` (commit `9985a57`).
- **Stray classical line (repo + live config):** Ubuntu's stock `/etc/nginx/nginx.conf`
  ships `ssl_protocols TLSv1.2 TLSv1.3;` in the `http` block. The server block overrides it,
  so live handshakes were already TLSv1.3-only, but the audit correctly flagged the stray
  line. Flattened it to TLSv1.3 and taught the script to do it and to `die` if any
  TLS<1.3 remains (commit `a1446fd`).
- **SSH still classical (needed a decision):** sshd offered `curve25519-sha256`,
  `ecdh-sha2-nistp256/384/521`. Fixing it can lock clients out, so it was **not** applied
  silently.

### The decision point

I stopped and asked Albert because the SSH change is lockout-sensitive, and the logs showed
no recent legitimate client version (only scanner probes). Options offered:

1. Apply PQ-only on port 22 now (recommended)
2. Test on port 2222 first
3. Leave SSH as-is for now

Albert chose **1 — apply on port 22 now**. The drop-in was installed only after `sshd -t`
passed; a reload does not drop existing sessions. `ssh.socket` is enabled, so it survives
reboot (`ssh.service` reading `disabled` is normal under socket activation).

## Final audit

```text
== 1. OpenSSL on this host
  PASS  OpenSSL 3.5.9 (3.5 or newer has ML-KEM)
  PASS  X25519MLKEM768 is available in the default provider

== 2. nginx configuration
  PASS  nginx uses OpenSSL 4.0.3
  PASS  ssl_ecdh_curve X25519MLKEM768
  PASS  ssl_protocols TLSv1.3
  PASS  ssl_protocols TLSv1.3

== 3. Live TLS handshakes to qimono.online:443
  PASS  X25519MLKEM768 handshake succeeded (Negotiated TLS1.3 group: X25519MLKEM768)
  PASS  classical group X25519 was refused
  PASS  classical group P-256 was refused

== 4. SSH key exchange
  info  client: OpenSSH_10.5p1 Ubuntu-gssapi-1ubuntu3.1, OpenSSL 4.0.3 29 Sep 2026
  PASS  sshd KexAlgorithms are post-quantum only: mlkem768x25519-sha256
  PASS  a classical-only client (curve25519-sha256) is refused by localhost

== Summary: 10 pass, 0 fail, 0 skip
Post-quantum only on everything that is installed and reachable.
```

Handshake spot checks:

- PQ SSH client: key exchange succeeds, then auth is denied on loopback (expected).
- Classical SSH client: `no matching key exchange method found. Their offer: mlkem768x25519-sha256,...`
- `curl` on this host is **GnuTLS** and fails the TLS handshake. That is the fail-fast
  working, not an outage. Test with an OpenSSL 3.5+ `s_client`, a PQ-capable browser, or a
  curl built against OpenSSL 3.5+.

## Residual risk / caveats

- Any SSH client older than OpenSSH **9.9** can no longer connect. Fleet clients are
  OpenSSH 10.4 (Windows Yogas) and 10.5 (this host). Keep the Hostinger web console as the
  out-of-band way back in.
- Root **password** login is still enabled (`00-qimono-rootlogin.conf`). It now runs over PQ
  key exchange, but SSH host/user authentication is still classical, so an active
  impersonation can still capture a password. Per `fleet/FAIL-FAST-PQ.md`, replace password
  root login once a PQ-authenticated tunnel exists.
- The site serves the placeholder `index.html` the script wrote; real services are future work.
- `qimono.vip` is still on another host; the shared reverse-proxy design remains open.

## Rollback

```sh
# SSH: back to distro defaults (classical fallback returns)
rm /etc/ssh/sshd_config.d/10-qimono-pq-only.conf
sshd -t && systemctl reload ssh

# nginx: remove site + certificate if ever needed
rm /etc/nginx/sites-enabled/qimono.online.conf
rm -rf /etc/letsencrypt/live/qimono.online /etc/letsencrypt/renewal/qimono.online.conf
nginx -t && systemctl reload nginx
```

Pre-run snapshot: `/root/pq-prerun-20261211T033101Z/`
(there was no prior nginx/www to restore).

## Reproduce on another host (AWS / future VPS)

1. Point DNS at the host; confirm with `dig +short`.
2. Snapshot existing nginx/www/sshd/code-server state under `/root/`.
3. `bash vps-ubuntu/scripts/setup-nginx-pq.sh --email <addr>`
4. Expect steps 1–5 to pass. Step 6 reaches 10/10 only once SSH is PQ-only too.
5. Apply `fleet/pq-only/sshd_config.d/10-qimono-pq-only.conf` deliberately (after `sshd -t`);
   keep the provider console open.
6. Re-run `check-pq-fail-fast.sh`.

## Lessons / gotchas

- `sshd -T` prints `KexAlgorithms` (capital K). Parse case-insensitively to avoid a false
  "cannot read" result.
- Ubuntu's stock `nginx.conf` has an http-level `ssl_protocols TLSv1.2 TLSv1.3;`. A
  server-level override makes live TLS 1.3-only, but the audit still flags the line; flatten it.
- GnuTLS `curl` cannot negotiate `X25519MLKEM768`, so `curl https://qimono.online` fails by
  design under PQ-only.
- `ssh.service` disabled + `ssh.socket` enabled is normal on current Ubuntu; verify the socket.
- `certbot` webroot needs public port 80 reachable; Hostinger allowed it (no change needed).
- Code-server was left untouched and does not affect this work.

## Commits from this run

- `9985a57` `check-pq-fail-fast`: case-insensitive `KexAlgorithms`
- `a1446fd` `setup-nginx-pq`: flatten stock `nginx.conf` `ssl_protocols`
- `a70e8f0` `vps-ubuntu`: record PQ-only nginx + sshd applied

## Sign-off

2026-12-11: `qimono.online` is served over post-quantum TLS, and SSH accepts post-quantum
key exchange only. Full audit 10/10. Done deliberately, in steps, with a backup and a rollback.
