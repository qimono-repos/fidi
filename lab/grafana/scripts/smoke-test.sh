#!/usr/bin/env bash
# End-to-end check of the FIDI observability lab by Qimono (TM).
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Needs: docker compose (or podman compose as $COMPOSE), curl, jq, and a
# textfile/fidi_pq_probe.prom (run weekly-probe.sh first).
#
# Proves the whole chain, not just that containers started:
#   probe file -> node-exporter -> Prometheus series -> recording rule
#   -> Grafana datasource health -> provisioned dashboard -> a query through
#   Grafana returns the numbers.

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
: "${GRAFANA_ADMIN_PASSWORD:?set GRAFANA_ADMIN_PASSWORD}"
compose="${COMPOSE:-docker compose}"
prom="http://127.0.0.1:9090"
graf="http://127.0.0.1:3000"
auth="admin:${GRAFANA_ADMIN_PASSWORD}"

[ -s textfile/fidi_pq_probe.prom ] || { echo "no textfile/fidi_pq_probe.prom; run scripts/weekly-probe.sh first" >&2; exit 1; }

fail() {
    echo "SMOKE TEST FAILED: $*" >&2
    $compose ps >&2 || true
    $compose logs --tail 80 >&2 || true
    exit 1
}

# wait_for DESCRIPTION SECONDS COMMAND...: retry COMMAND every 3 s.
wait_for() {
    local what="$1" secs="$2"; shift 2
    local end=$((SECONDS + secs))
    until "$@" >/dev/null 2>&1; do
        [ "$SECONDS" -lt "$end" ] || fail "timed out waiting for $what"
        sleep 3
    done
    echo "ok: $what"
}

prom_has() { # PROMQL: true when the instant query returns at least one sample
    curl -fsS --get "$prom/api/v1/query" --data-urlencode "query=$1" \
        | jq -e '.status == "success" and (.data.result | length) > 0'
}

$compose up -d

wait_for "Prometheus ready" 120 curl -fsS "$prom/-/ready"
wait_for "probe series scraped (fidi_pq_hosts)" 150 prom_has 'fidi_pq_hosts'
wait_for "recording rule evaluated (fidi:pq_ready_ratio)" 150 prom_has 'fidi:pq_ready_ratio'
wait_for "rules loaded (3 alerts)" 60 bash -c \
    "curl -fsS $prom/api/v1/rules | jq -e '[.data.groups[].rules[] | select(.type==\"alerting\")] | length == 3'"

wait_for "Grafana healthy" 120 curl -fsS "$graf/api/health"
wait_for "datasource fidi-prometheus answers" 60 bash -c \
    "curl -fsS -u '$auth' $graf/api/datasources/uid/fidi-prometheus/health | jq -e '.status == \"OK\"'"
wait_for "dashboard fidi-pq-weekly provisioned" 60 bash -c \
    "curl -fsS -u '$auth' $graf/api/dashboards/uid/fidi-pq-weekly | jq -e '.dashboard.panels | length >= 8'"

# One query through Grafana's own query API, the path a panel takes.
body='{"from":"now-5m","to":"now","queries":[{"refId":"A","datasource":{"type":"prometheus","uid":"fidi-prometheus"},"expr":"sum(fidi_pq_hosts)","instant":true}]}'
total="$(curl -fsS -u "$auth" -H 'Content-Type: application/json' -d "$body" "$graf/api/ds/query" \
    | jq -r '.results.A.frames[0].data.values[1][0]')"
if [ "$total" = "null" ] || [ "${total%.*}" -le 0 ]; then
    fail "query through Grafana returned '$total'"
fi
echo "ok: Grafana query sum(fidi_pq_hosts) = $total"

echo
echo "Whole chain works: probe file -> node-exporter -> Prometheus -> rules -> Grafana."
