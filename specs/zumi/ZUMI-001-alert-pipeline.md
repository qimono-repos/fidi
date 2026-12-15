# ZUMI-001: Alert pipeline, Alertmanager and webhook

Status: draft
Milestone: M0
Depends on: lab/grafana (done, commit b4e3c67)

## Why

Prometheus evaluates the alert rules in `lab/grafana/prometheus/rules/` but
delivers nothing: an alert turns red in a web page nobody watches. Delivery is
Alertmanager's job.

## Scope

- Add Alertmanager to `lab/grafana/compose.yaml` (pinned, fully qualified
  image, loopback only, like the rest of the stack).
- Point Prometheus at it (`alerting.alertmanagers`).
- One webhook receiver that posts to the Gardisto mailbox (ZUMI-002) through
  the post-quantum tunnel, never over the open internet.
- Routing by `severity`: `critical`, `warning`, `info`. Group by `alertname`
  and `mode`; `group_wait` 1m, `repeat_interval` 12h.
- Add a `critical` rule to exercise the path end to end (candidate: Prometheus
  cannot scrape the fidi-pq job for 10 minutes, `up{job="fidi-pq"} == 0`).

## Out of scope

Email, Slack, Grafana-managed alerting (possible later; one source of alerts
is enough for now).

## Design

Alertmanager sends its standard webhook JSON (version 4) to
`http://127.0.0.1:<tunnel-port>/v1/alerts`. The local end of an SSH or
Rosenpass/WireGuard tunnel forwards to Gardisto. HQ only connects outward.

## Acceptance criteria

- [ ] AC1 `amtool check-config` passes in CI.
- [ ] AC2 The smoke test fires a synthetic alert and sees it delivered to a
      stub webhook receiver (CI, no Gardisto needed).
- [ ] AC3 With the tunnel down, delivery fails and Alertmanager retries; no
      alert goes anywhere else (no fallback route).
- [ ] AC4 A resolved alert is delivered as `"status": "resolved"`.

## Open questions

- Tunnel choice: SSH `-R`/`-L` (works today, PQ kex) or Rosenpass/WireGuard
  (planned for the fleet).
