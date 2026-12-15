# ZUMI-002: Mailbox API on Gardisto

Status: draft
Milestone: M0
Depends on: ZUMI-001

## Why

HQ is behind NAT and loopback-only; phones and watches roam. Both can reach
Gardisto (the Hostinger VPS, qimono.online), which already serves nginx with
`ssl_ecdh_curve X25519MLKEM768;` and nothing else. Gardisto keeps the current
alerts like a mailbox; devices check it.

## Scope

- A small service on Gardisto, loopback only, behind nginx.
- Receives Alertmanager webhooks (from the tunnel only).
- Serves the current alert state to authenticated devices.

## Out of scope

Push (UnifiedPush/ntfy) is phase 2, decided when an alert needs seconds.
Multi-user accounts.

## Contract (v1)

`POST /v1/alerts` (tunnel side only, never routed through public nginx):
Alertmanager webhook JSON. Stored as the latest state per alert fingerprint.

`GET /v1/inbox?since=<cursor>` (public side, through nginx):

```json
{
  "cursor": "2026-12-15T04:10:00Z#42",
  "alerts": [
    {
      "id": "fingerprint",
      "name": "FidiPqHostRegressed",
      "severity": "warning",
      "status": "firing",
      "summary": "example.org stopped negotiating post-quantum key exchange (hybrid mode)",
      "starts_at": "2026-12-15T04:00:00Z",
      "ends_at": null
    }
  ],
  "zumado_suggested": false
}
```

- Auth: one bearer token per device, created by hand on Gardisto, revocable.
- `zumado_suggested` is true when any `critical` alert is firing (ZUMI-007).
- Language: Rust (same rustls/aws-lc-rs stack as the probe) or Guile; decided
  under P1 before code. Tokens and alert history never leave Gardisto.

## Acceptance criteria

- [ ] AC1 nginx config for `/v1/` keeps `ssl_ecdh_curve X25519MLKEM768;` only;
      `check-pq-fail-fast.sh` passes; a classical-only client is refused.
- [ ] AC2 Without a valid token: 401, no body detail.
- [ ] AC3 `since` cursor returns only changes after the cursor; repeated
      polling with the same cursor returns an empty list.
- [ ] AC4 A resolved alert appears once as `resolved`, then disappears.
- [ ] AC5 `POST /v1/alerts` is unreachable from the internet (tested from
      outside Gardisto).

## Open questions

- Rust (axum) or Guile (fibers) for the service.
