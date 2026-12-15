# Weekly quantum-ready report: Prometheus and Grafana

Part of FIDI by Qimono (TM). Every Monday `fidi-pq-probe` (Rust) tests which
hosts complete a TLS handshake when the client offers **only** post-quantum
key exchange. This lab keeps every result in Prometheus and draws the history
in Grafana: "how quantum-ready is the internet, week by week".

```
fidi-pq-probe --prom-dir textfile/        weekly (systemd timer or launchd)
      | textfile/fidi_pq_probe.prom
      v
node-exporter, textfile collector         republishes the file on every scrape
      v
Prometheus                                scrape 60 s, keep 400 days, rules, alerts
      v
Grafana                                   datasource + dashboard provisioned from git
```

Everything here is code in git: the metrics (Rust), the scrape config, the
rules and their unit tests, the datasource, the dashboard, the schedulers.
CI (`grafana-lab` job) runs the real probe and the whole chain on every push.

## 1. Why the probe does not serve metrics itself

Prometheus **pulls**: it calls `GET /metrics` on its targets every
`scrape_interval`. That fits a server that is always running. The probe is a
**batch job**: it runs for a minute once a week and exits, so there is
nothing to call most of the time.

Two standard answers:

| Option | How | Verdict here |
|---|---|---|
| Textfile collector | The job writes a `.prom` file; node_exporter (already running) serves it | **Chosen.** No extra service, the file survives restarts, the last result stays visible |
| Pushgateway | The job pushes to a small server that Prometheus scrapes | Extra service to secure; meant for jobs that cannot write a local file |

Two details that matter in the Rust code (`write_prometheus_file`):

- **Atomic write.** node_exporter may read the directory at any moment. The
  probe writes `.fidi_pq_probe.prom.<pid>` and then `rename`s it. A rename on
  the same filesystem is atomic, so a reader sees the old file or the new
  one, never half of one. The test `prometheus_file_is_written_whole` checks
  that nothing is left behind.
- **Zeros are written.** Pure ML-KEM mode has 0 passing hosts today. If the
  probe skipped zero counts, Grafana would show "No data" instead of 0%.

## 2. The metrics

The Prometheus text format is one sample per line:
`name{label="value",...} number`, with `# HELP` and `# TYPE` lines on top.

| Metric | Labels | Meaning |
|---|---|---|
| `fidi_pq_host_state` | `host`, `mode` | 0 down, 1 classical, 2 post-quantum |
| `fidi_pq_hosts` | `mode`, `status` | how many hosts per verdict |
| `fidi_pq_handshake_seconds` | `host`, `mode` | handshake time, only for hosts that passed |
| `fidi_pq_last_run_timestamp_seconds` | `mode`, `group` | when the probe last ran; `group` is the one key exchange offered |

Lessons inside this table:

- **Gauge, not counter.** A counter only goes up (requests served). These
  numbers go up and down, so they are gauges. `rate()` is for counters only.
- **Units in the name, base units in the value.** `_seconds`, not `_ms`; the
  Rust code divides milliseconds by 1000. Grafana formats the rest.
- **Encoding an enum.** The Prometheus textbook way is one series per state
  (`status="pq"` with value 1, the others 0). Here the host state is a number
  instead, because a Grafana **state timeline** wants one series per host
  with a value it can map to a color. Trade-off: you cannot `sum` the codes
  meaningfully, which is why `fidi_pq_hosts` carries the counts separately.
- **Cardinality.** Every distinct label set is a separate series kept for
  400 days. 38 hosts x 2 modes is tiny. A label like `detail` (free error
  text) would create new series whenever the text changes, so it stays in
  the CSV and out of Prometheus.
- **`_timestamp_seconds` for freshness.** A weekly job's most common failure
  is silently not running. Publishing "when did I last run" turns that into
  an alert (section 3).

## 3. Prometheus: rules, alerts, and tests for them

`prometheus/rules/fidi-pq.rules.yml` holds three ideas worth knowing for any
SRE interview.

**Recording rule.** `fidi:pq_ready_ratio` is computed every minute and stored
as its own series:

```promql
sum by (mode) (fidi_pq_hosts{status="pq"})
/
sum by (mode) (fidi_pq_hosts{status=~"pq|classical"})
```

The denominator excludes `down` on purpose: a host we could not reach gave no
verdict. Naming convention `level:metric:operation`; a colon in the name says
"this is derived, not scraped".

**Alerts.**

- `FidiPqProbeStale`: `time() - max by (mode) (fidi_pq_last_run_timestamp_seconds) > 8 * 86400`.
  The timer stopped.
- `FidiPqProbeMissing`: `absent(fidi_pq_last_run_timestamp_seconds)`. The file
  is gone. The stale alert alone cannot catch this: with no series there is
  nothing to be old. Every "is it stale" alert needs an "is it there" twin.
- `FidiPqHostRegressed`: a host that passed a week ago and now refuses.

```promql
fidi_pq_host_state == 1
and on (host, mode)
fidi_pq_host_state offset 7d == 2
```

  `offset 7d` reads the value from a week ago. `== 1` without `bool` is a
  **filter**: it keeps only matching series. `and on (host, mode)` keeps a
  left-side series only if the right side has one with the same host and mode.

`for: 1h` means the condition must hold for an hour before the alert fires,
which absorbs a single bad scrape.

**Rule unit tests.** `prometheus/tests/fidi-pq.rules.test.yml` feeds
synthetic series to `promtool test rules` and states which alerts must fire
when. Series notation: `2x167` is the value 2 for 168 samples. CI runs:

```bash
cd lab/grafana/prometheus
promtool check config prometheus.yml
promtool test rules tests/fidi-pq.rules.test.yml
```

Testing alerts like code is the part most teams skip; it is a strong talking
point.

## 4. Grafana: provisioning and the panels

Nothing is clicked together. At startup Grafana reads:

- `grafana/provisioning/datasources/prometheus.yml`: the Prometheus
  datasource with a fixed `uid: fidi-prometheus`;
- `grafana/provisioning/dashboards/fidi.yml`: "load every JSON file in
  `/etc/grafana/dashboards`", with UI edits refused so git stays the truth;
- `grafana/dashboards/fidi-pq-weekly.json`: the dashboard.

The dashboard, panel by panel, with the PromQL behind each:

| Panel | Type | Query | Teaches |
|---|---|---|---|
| Post-quantum ready (hybrid) | stat | `fidi:pq_ready_ratio{mode="hybrid"}` | using a recording rule; `percentunit`; thresholds |
| Pure ML-KEM ready | stat | `fidi:pq_ready_ratio{mode="pure"}` | same rule, other label |
| Hosts by verdict | stat | `fidi_pq_hosts{mode="$mode"}` | `$mode` dashboard variable; `{{status}}` legend; color overrides |
| Time since the last probe | stat | `time() - max(fidi_pq_last_run_timestamp_seconds)` | freshness on the screen, same threshold as the alert |
| Week by week | time series | `fidi:pq_ready_ratio` | `stepAfter` lines, because the value changes once a week |
| Every host, every week | state timeline | `fidi_pq_host_state{mode="$mode"}` | value mappings 0/1/2 to down/classical/post-quantum |
| Refusing now | table | `fidi_pq_host_state{mode="$mode"} == 1` | filter comparison; instant query; organize transformation |
| Handshake time | bar gauge | `sort_desc(fidi_pq_handshake_seconds{mode="$mode"})` | sorting; seconds as the unit |

To change the dashboard: edit in the Grafana UI on a scratch copy, export the
JSON, and commit it here; or edit the JSON directly.

## 5. Security

- Ports bind to `127.0.0.1` only. From another machine, the way in is an SSH
  tunnel, and the fleet's SSH accepts only `mlkem768x25519-sha256`
  (dotfiles, `scripts/ssh-pq/`):

  ```bash
  ssh -L 3000:127.0.0.1:3000 neo     # then open http://localhost:3000
  ```

  That keeps P3 (no classical key agreement on the wire) without depending
  on a Grafana TLS setting that, as far as we know, cannot be restricted to
  ML-KEM groups.
- No default password. `docker compose up` stops with an error unless
  `GRAFANA_ADMIN_PASSWORD` is set. Keep it in a password manager, not in git.
- Grafana's update checks, analytics and news feed are off: no calls home.
- node-exporter runs only the textfile collector. Inside a container the
  default collectors would describe the container, not the machine.

## 6. Run it

**Once, by hand (any machine with Docker or Podman):**

```bash
cargo build --release --locked --manifest-path rust/Cargo.toml
lab/grafana/scripts/weekly-probe.sh          # writes lab/grafana/textfile/fidi_pq_probe.prom
cd lab/grafana
export GRAFANA_ADMIN_PASSWORD='...'          # from your password manager
docker compose up -d                         # or: podman compose up -d
scripts/smoke-test.sh                        # proves the whole chain
```

Then `http://localhost:3000`, user `admin`. The dashboard is the home page.

**Weekly, on the Pi or any Linux box (systemd user timer):**

```bash
mkdir -p ~/.config/systemd/user
cp lab/grafana/systemd/fidi-pq-probe.{service,timer} ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now fidi-pq-probe.timer
loginctl enable-linger "$USER"               # run even when nobody is logged in
systemctl --user list-timers fidi-pq-probe.timer
```

The unit expects the repo at `~/fidi`. `Persistent=yes` catches up a run
missed while the machine was off.

**Weekly, on the Neo (launchd):**

```bash
repo="$HOME/fidi"
mkdir -p "$repo/lab/grafana/out"
sed "s|__REPO__|$repo|g" "$repo/lab/grafana/launchd/online.qimono.fidi-pq-probe.plist" \
    > ~/Library/LaunchAgents/online.qimono.fidi-pq-probe.plist
launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/online.qimono.fidi-pq-probe.plist
launchctl kickstart "gui/$(id -u)/online.qimono.fidi-pq-probe"   # one run now
```

**Real host metrics** (CPU, memory, disk) need node_exporter running natively
(`brew install node_exporter`, `apt install prometheus-node-exporter`); add
the machines under the commented `fleet` job in `prometheus/prometheus.yml`.
Pass the same textfile directory with `--collector.textfile.directory` and
the native exporter can replace the container one.

## 7. Practice: PromQL drills

Open Prometheus at `http://localhost:9090` and predict each answer before you
run it.

1. `fidi_pq_hosts{mode="hybrid"}`: three series. Why three and not two?
2. `sum by (status) (fidi_pq_hosts)`: what does adding both modes mean, and is
   it useful?
3. `count(fidi_pq_host_state{mode="hybrid"} == 2)`: should equal one of the
   series from drill 1. Which?
4. `fidi_pq_host_state{mode="hybrid"} == bool 2`: compare with drill 3. What
   does `bool` change?
5. `fidi:pq_ready_ratio - fidi:pq_ready_ratio offset 7d`: week-over-week
   change. When is it empty?
6. `max_over_time(fidi_pq_host_state{mode="pure"}[90d]) == 2`: has any host
   ever passed pure mode in 90 days?
7. Write the inverse of `FidiPqHostRegressed`: hosts that became
   post-quantum this week. A Grafana annotation from that query marks the day
   a site upgraded.

## 8. For the resume

- Instrumented a Rust batch job with Prometheus metrics (textfile collector,
  atomic writes, gauge design, label cardinality).
- Recording rules and alerting rules with `promtool` unit tests in CI.
- Grafana datasource and dashboard provisioned as code; end-to-end smoke test
  (probe, exporter, Prometheus, rules, Grafana API) in GitHub Actions.
- Loopback-only services reached through post-quantum SSH tunnels.
