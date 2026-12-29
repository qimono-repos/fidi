# fidi-pq-probe

Rust because: memory-safe TLS client that talks to untrusted servers, built on
a rustls provider whose only key exchange group is post-quantum (language
exception on record in `qimono-repos/fundamento`, `policies/P1-language.md`).

Part A of [wiki/proposals/rust-sim-core.md](../../wiki/proposals/rust-sim-core.md).
It builds the Qimono (TM) post-quantum whitelist and will replace the OpenSSL
subprocess in `scripts/pq-probe.scm` after one weekly cross-check in CI.

New to the words? Start at [the post-quantum map](../../wiki/post-quantum-map.md).

## What it does

For each host it opens a TLS 1.3 connection whose ClientHello offers exactly
one key exchange group, and records the verdict:

| Mode | Offered group | Passes only if |
|---|---|---|
| `hybrid` | `X25519MLKEM768` (RFC 10024) | the server negotiates ML-KEM-768 combined with X25519 |
| `pure` | `MLKEM768` | the server negotiates ML-KEM-768 with no classical component |

No classical group exists in the offer, so there is nothing to fall back to
(P3, fail fast). If this build cannot offer the group, the run stops with
exit code 1 instead of reporting every host as classical.

Statuses: `pq` (whitelist), `classical` (refused a post-quantum-only offer),
`down` (no connection or broken handshake; not a verdict).

## Usage

```bash
cd rust
cargo build --release
target/release/fidi-pq-probe --mode both ../lab/pq-probe-hosts.txt out/
```

Outputs:

- `out/pq-probe.csv`, `out/pq-whitelist.md` (hybrid; same file names as the
  Guile probe, so the weekly series continues);
- `out/pq-probe-pure.csv`, `out/pq-whitelist-pure.md` (pure).

With `--prom-dir DIR` it also writes `DIR/fidi_pq_probe.prom` in Prometheus
text format, for node_exporter's textfile collector. That file feeds the
weekly Grafana report: [lab/grafana/README.md](../../lab/grafana/README.md).

CSV columns: `host,status,group,signature,detail,tested_at` (identical to the
Guile probe) then `mode,handshake_ms,cert_check`.

- `signature` is the TLS 1.3 CertificateVerify scheme the server used
  (authentication), for example `ECDSA_NISTP256_SHA256`. The handshake
  signature is really verified; a server cannot pass without its key.
- `cert_check` is `valid` when the chain verifies against the Mozilla roots,
  otherwise the reason. A bad chain is recorded, not used to hide the key
  exchange verdict. It also exposes TLS interception: behind a proxy with its
  own CA you see `UnknownIssuer`, and the verdict describes the proxy, not the
  host.

## Tests

```bash
cd rust && cargo test
```

The end-to-end tests start real rustls servers on 127.0.0.1, each speaking one
group (`X25519MLKEM768`, `MLKEM768` or classical `X25519`), and check every
mode against every server, plus a closed port. No network needed.

## Not done yet

- Guix package (`cargo-build-system`, crate inputs via
  `guix import crate --recursive`).
- `fidi mcp` tool `pq_probe`.
- Removing the OpenSSL path from `scripts/pq-probe.scm` after the first
  weekly CI cross-check passes.
