#!/usr/bin/env bash
# FIDI weekly post-quantum probe by Qimono (TM).
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Runs fidi-pq-probe in both modes and leaves textfile/fidi_pq_probe.prom for
# node_exporter's textfile collector. Called by the systemd timer (Linux,
# the Pi) or launchd (macOS, the Neo); safe to run by hand.
#
# Fail fast: no probe binary, no run. Host results never fail the run; only
# a probe that cannot offer a post-quantum group does (exit code 1).

set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
lab="$(dirname "$here")"
repo="$(cd "$lab/../.." && pwd)"

probe="${FIDI_PQ_PROBE:-$repo/rust/target/release/fidi-pq-probe}"
hosts="${FIDI_PQ_HOSTS:-$repo/lab/pq-probe-hosts.txt}"
textfile="${FIDI_PQ_TEXTFILE_DIR:-$lab/textfile}"
out="${FIDI_PQ_OUT:-$lab/out/$(date -u +%Y-%m-%d)}"

if [ ! -x "$probe" ]; then
    echo "fidi weekly probe: no probe binary at $probe" >&2
    echo "build it first: cargo build --release --locked --manifest-path $repo/rust/Cargo.toml" >&2
    exit 1
fi

"$probe" --mode both --prom-dir "$textfile" "$hosts" "$out"
