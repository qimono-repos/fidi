// FIDI: a quantum-ready software suite by Qimono (TM)
// Copyright (C) 2026 Albert Gruning
// SPDX-License-Identifier: AGPL-3.0-or-later

//! Offline end-to-end tests: real TLS 1.3 servers on 127.0.0.1, each
//! configured with ONE key exchange group, probed by the real client.

use std::io::Read;
use std::net::TcpListener;
use std::sync::Arc;
use std::thread;
use std::time::Duration;

use fidi_pq_probe::{probe, Mode, Status};
use rustls::crypto::{aws_lc_rs, SupportedKxGroup};
use rustls::pki_types::{PrivateKeyDer, PrivatePkcs8KeyDer};
use rustls::{ServerConfig, ServerConnection};

/// Start a one-shot TLS server that only speaks `group`. Returns its port.
fn server(group: &'static dyn SupportedKxGroup) -> u16 {
    let ck = rcgen::generate_simple_self_signed(vec!["localhost".into()]).unwrap();
    let cert = ck.cert.der().clone();
    let key = PrivateKeyDer::Pkcs8(PrivatePkcs8KeyDer::from(ck.signing_key.serialize_der()));
    let mut provider = aws_lc_rs::default_provider();
    provider.kx_groups = vec![group];
    let config = Arc::new(
        ServerConfig::builder_with_provider(Arc::new(provider))
            .with_protocol_versions(&[&rustls::version::TLS13])
            .unwrap()
            .with_no_client_auth()
            .with_single_cert(vec![cert], key)
            .unwrap(),
    );
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let port = listener.local_addr().unwrap().port();
    thread::spawn(move || {
        if let Ok((mut sock, _)) = listener.accept() {
            let mut conn = ServerConnection::new(config).unwrap();
            let _ = (|| -> std::io::Result<()> {
                while conn.is_handshaking() {
                    conn.complete_io(&mut sock)?;
                }
                let mut buf = [0u8; 16];
                let _ = conn.reader().read(&mut buf);
                conn.complete_io(&mut sock)?;
                Ok(())
            })();
        }
    });
    port
}

fn probe_local(port: u16, mode: Mode) -> fidi_pq_probe::ProbeResult {
    probe(
        &format!("localhost:{port}"),
        mode,
        Duration::from_secs(5),
        None,
    )
    .unwrap()
}

#[test]
fn hybrid_server_passes_hybrid_probe() {
    let r = probe_local(server(aws_lc_rs::kx_group::X25519MLKEM768), Mode::Hybrid);
    assert_eq!(r.status, Status::Pq, "{r:?}");
    assert_eq!(r.group, "X25519MLKEM768");
    assert!(
        !r.signature.is_empty(),
        "handshake signature scheme recorded"
    );
    assert!(
        r.cert_check.starts_with("invalid"),
        "self-signed chain is reported, not hidden"
    );
}

#[test]
fn classical_server_is_refused() {
    let r = probe_local(server(aws_lc_rs::kx_group::X25519), Mode::Hybrid);
    assert_eq!(r.status, Status::Classical, "{r:?}");
    assert!(r.group.is_empty());
}

#[test]
fn pure_server_passes_pure_probe_only() {
    let r = probe_local(server(aws_lc_rs::kx_group::MLKEM768), Mode::Pure);
    assert_eq!(r.status, Status::Pq, "{r:?}");
    assert_eq!(r.group, "MLKEM768");

    let r = probe_local(server(aws_lc_rs::kx_group::MLKEM768), Mode::Hybrid);
    assert_eq!(
        r.status,
        Status::Classical,
        "a pure-only server cannot pass a hybrid-only offer: {r:?}"
    );
}

#[test]
fn hybrid_server_fails_pure_probe() {
    let r = probe_local(server(aws_lc_rs::kx_group::X25519MLKEM768), Mode::Pure);
    assert_eq!(r.status, Status::Classical, "{r:?}");
}

#[test]
fn nothing_listening_is_down_not_classical() {
    let port = {
        let l = TcpListener::bind("127.0.0.1:0").unwrap();
        l.local_addr().unwrap().port()
    };
    let r = probe_local(port, Mode::Hybrid);
    assert_eq!(r.status, Status::Down, "{r:?}");
}
