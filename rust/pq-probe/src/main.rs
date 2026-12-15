// FIDI: a quantum-ready software suite by Qimono (TM)
// Copyright (C) 2026 Albert Gruning
// SPDX-License-Identifier: AGPL-3.0-or-later

//! fidi-pq-probe [--mode hybrid|pure|both] [--timeout SECONDS] [--prom-dir DIR]
//!               HOSTS-FILE OUT-DIR
//!
//! Writes OUT-DIR/pq-probe.csv and OUT-DIR/pq-whitelist.md (hybrid mode) and
//! OUT-DIR/pq-probe-pure.csv and OUT-DIR/pq-whitelist-pure.md (pure mode).
//! With --prom-dir, also DIR/fidi_pq_probe.prom for node_exporter's textfile
//! collector (lab/grafana/README.md).
//! Exit code 1 on usage errors or when this build cannot offer a
//! post-quantum group (fail fast); host results never change the exit code.

use std::path::PathBuf;
use std::process::ExitCode;
use std::time::Duration;

use fidi_pq_probe::{parse_hosts, run, write_prometheus_file, FatalError, Mode, Status};

const USAGE: &str = "usage: fidi-pq-probe [--mode hybrid|pure|both] [--timeout SECONDS] \
                     [--prom-dir DIR] HOSTS-FILE OUT-DIR";

fn main() -> ExitCode {
    match real_main() {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            eprintln!("fidi-pq-probe: {e}");
            ExitCode::FAILURE
        }
    }
}

fn real_main() -> Result<(), FatalError> {
    let mut modes = vec![Mode::Hybrid];
    let mut timeout = Duration::from_secs(10);
    let mut prom_dir: Option<PathBuf> = None;
    let mut positional = Vec::new();
    let mut args = std::env::args().skip(1);
    while let Some(a) = args.next() {
        match a.as_str() {
            "--mode" => {
                let v = args.next().ok_or_else(|| FatalError::Usage(USAGE.into()))?;
                modes = match v.as_str() {
                    "both" => vec![Mode::Hybrid, Mode::Pure],
                    m => vec![Mode::parse(m).ok_or_else(|| FatalError::Usage(USAGE.into()))?],
                };
            }
            "--timeout" => {
                let v = args.next().ok_or_else(|| FatalError::Usage(USAGE.into()))?;
                let secs: u64 = v.parse().map_err(|_| FatalError::Usage(USAGE.into()))?;
                timeout = Duration::from_secs(secs);
            }
            "--prom-dir" => {
                let v = args.next().ok_or_else(|| FatalError::Usage(USAGE.into()))?;
                prom_dir = Some(PathBuf::from(v));
            }
            "-h" | "--help" => {
                println!("{USAGE}");
                return Ok(());
            }
            "--version" => {
                println!("fidi-pq-probe {}", env!("CARGO_PKG_VERSION"));
                return Ok(());
            }
            _ => positional.push(a),
        }
    }
    if positional.len() != 2 {
        return Err(FatalError::Usage(USAGE.into()));
    }
    let hosts = parse_hosts(&std::fs::read_to_string(&positional[0])?);
    let out = PathBuf::from(&positional[1]);

    let mut runs = Vec::new();
    for mode in modes {
        println!(
            "== {} mode: offering only {} ==",
            mode.as_str(),
            mode.group_name()
        );
        let results = run(&hosts, mode, timeout, &out)?;
        let count = |s: Status| results.iter().filter(|r| r.status == s).count();
        let (csv, md) = mode.file_stem();
        println!(
            "\n{} post-quantum, {} classical, {} down. Wrote {}/{} and {}/{}\n",
            count(Status::Pq),
            count(Status::Classical),
            count(Status::Down),
            out.display(),
            csv,
            out.display(),
            md
        );
        runs.push((mode, results));
    }
    if let Some(dir) = prom_dir {
        let path = write_prometheus_file(&dir, &runs)?;
        println!("Wrote {} (Prometheus text format)", path.display());
    }
    Ok(())
}
