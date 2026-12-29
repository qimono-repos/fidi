// FIDI: a quantum-ready software suite by Qimono (TM)
// Copyright (C) 2026 Albert Gruning
// SPDX-License-Identifier: AGPL-3.0-or-later

//! fidi-pq-probe: probe TLS hosts with a client that offers ONLY
//! post-quantum key exchange, and build the Qimono (TM) whitelist.
//!
//! The client's key exchange list holds exactly one group. No classical
//! group is ever compiled into the offer (P3, fail fast, never fall back),
//! so a host can only pass by really negotiating ML-KEM.
//!
//! Statuses, the same as `guile/fidi/pq-probe.scm`:
//!
//! - `pq`: the server negotiated the offered post-quantum group (whitelist);
//! - `classical`: the server answered but refused a post-quantum-only offer;
//! - `down`: no TCP connection, a timeout, or a broken handshake. Not a
//!   verdict about the server.
//!
//! New to this? [The post-quantum map][map] explains the words, from public keys
//! to ML-KEM, and the rule behind each verdict.
//!
//! [map]: https://github.com/qimono-repos/fidi/blob/trunk/wiki/post-quantum-map.md
//!
//! # How a verdict is reached
//!
//! ```text
//! client                                   server
//!   |---- ClientHello, one group: ML-KEM ---->|
//!   |<--- ServerHello with that group --------|  Status::Pq
//!   |<--- alert: handshake_failure -----------|  Status::Classical
//!   |          (silence, reset)               |  Status::Down
//! ```
//!
//! # Examples
//!
//! Probe one host. This needs the network, so it is compiled and not run:
//!
//! ```no_run
//! use fidi_pq_probe::{probe, Mode, Status};
//! use std::time::Duration;
//!
//! # fn main() -> Result<(), fidi_pq_probe::FatalError> {
//! let result = probe("qimono.online", Mode::Hybrid, Duration::from_secs(10), None)?;
//! if result.status == Status::Pq {
//!     println!("{} speaks {}", result.host, result.group);
//! }
//! # Ok(())
//! # }
//! ```

#![warn(missing_docs)]

use std::fmt;
use std::io::{self, Write};
use std::net::{TcpStream, ToSocketAddrs};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use rustls::client::danger::{HandshakeSignatureValid, ServerCertVerified, ServerCertVerifier};
use rustls::client::WebPkiServerVerifier;
use rustls::crypto::{aws_lc_rs, CryptoProvider, SupportedKxGroup};
use rustls::pki_types::{CertificateDer, ServerName, UnixTime};
use rustls::{
    AlertDescription, ClientConfig, ClientConnection, DigitallySignedStruct, RootCertStore,
    SignatureScheme,
};

/// Which post-quantum offer the client makes.
///
/// Both are safe against a quantum computer. Why there are two, and why an
/// offer never includes the old way alone: [hybrid key agreement][hybrid].
///
/// [hybrid]: https://github.com/qimono-repos/fidi/blob/trunk/wiki/hybrid-key-agreement.md
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Mode {
    /// The new way and the old way together: an attacker must break both.
    ///
    /// TLS calls it `X25519MLKEM768`.
    Hybrid,
    /// The new way alone: [ML-KEM][mlkem], with no classical part.
    ///
    /// TLS calls it `MLKEM768`.
    ///
    /// [mlkem]: https://github.com/qimono-repos/fidi/blob/trunk/wiki/ml-kem.md
    Pure,
}

impl Mode {
    /// The one key exchange group this mode offers, as rustls knows it.
    pub fn group(self) -> &'static dyn SupportedKxGroup {
        match self {
            Mode::Hybrid => aws_lc_rs::kx_group::X25519MLKEM768,
            Mode::Pure => aws_lc_rs::kx_group::MLKEM768,
        }
    }

    /// The group's name as TLS writes it, for example `X25519MLKEM768`.
    pub fn group_name(self) -> &'static str {
        match self {
            Mode::Hybrid => "X25519MLKEM768",
            Mode::Pure => "MLKEM768",
        }
    }

    /// The mode's name on the command line and in the reports.
    ///
    /// [`Mode::parse`] reads it back.
    pub fn as_str(self) -> &'static str {
        match self {
            Mode::Hybrid => "hybrid",
            Mode::Pure => "pure",
        }
    }

    /// Reads a mode from its name. Any other text gives `None`.
    ///
    /// # Examples
    ///
    /// ```
    /// use fidi_pq_probe::Mode;
    ///
    /// assert_eq!(Mode::parse("pure"), Some(Mode::Pure));
    /// assert_eq!(Mode::parse("classical"), None);
    /// ```
    pub fn parse(s: &str) -> Option<Mode> {
        match s {
            "hybrid" => Some(Mode::Hybrid),
            "pure" => Some(Mode::Pure),
            _ => None,
        }
    }

    /// Output file names. Hybrid keeps the historical names so the weekly
    /// whitelist series continues without a break.
    pub fn file_stem(self) -> (&'static str, &'static str) {
        match self {
            Mode::Hybrid => ("pq-probe.csv", "pq-whitelist.md"),
            Mode::Pure => ("pq-probe-pure.csv", "pq-whitelist-pure.md"),
        }
    }
}

/// The verdict about one host.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Status {
    /// The server negotiated the post-quantum group. It goes on the whitelist.
    Pq,
    /// The server answered, and refused an offer without classical groups.
    Classical,
    /// Nothing to judge: no connection, a timeout, or a broken handshake.
    Down,
}

impl fmt::Display for Status {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(match self {
            Status::Pq => "pq",
            Status::Classical => "classical",
            Status::Down => "down",
        })
    }
}

/// One probed host. The first five fields match the Guile probe's CSV.
#[derive(Clone, Debug)]
pub struct ProbeResult {
    /// The entry from the hosts file, with its port if it had one.
    pub host: String,
    /// The verdict.
    pub status: Status,
    /// Negotiated key exchange group, empty unless `Pq`.
    pub group: String,
    /// How the server proved who it is, empty unless known. Reported and not
    /// judged: [signatures are another question][sig].
    ///
    /// [sig]: https://github.com/qimono-repos/fidi/blob/trunk/wiki/post-quantum-signatures.md
    pub signature: String,
    /// Why the host did not pass, in words. Empty when it passed.
    pub detail: String,
    /// The offer that was made.
    pub mode: Mode,
    /// Milliseconds from connecting to a finished handshake, for hosts that passed.
    pub handshake_ms: Option<u128>,
    /// "valid" if the chain verifies against the Mozilla roots, else the reason.
    pub cert_check: String,
}

/// Errors that stop the whole run (fail fast), as opposed to a host result.
#[derive(Debug)]
pub enum FatalError {
    /// The program was called or configured wrongly.
    Usage(String),
    /// This build cannot offer the post-quantum group, so no verdict would be true.
    NoPostQuantum(String),
    /// A file or directory could not be read or written.
    Io(io::Error),
}

impl fmt::Display for FatalError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            FatalError::Usage(s) => write!(f, "{s}"),
            FatalError::NoPostQuantum(s) => write!(f, "no post-quantum key exchange: {s}"),
            FatalError::Io(e) => write!(f, "{e}"),
        }
    }
}

impl From<io::Error> for FatalError {
    fn from(e: io::Error) -> Self {
        FatalError::Io(e)
    }
}

/// A crypto provider whose ONLY key exchange group is `mode`'s group.
///
/// This is where "never fall back" is enforced: a group that is not in the
/// list cannot be negotiated.
///
/// # Errors
///
/// [`FatalError::NoPostQuantum`] if the group cannot be used for TLS 1.3. The
/// run must stop then, or a broken client would report every host as classical.
///
/// # Examples
///
/// ```
/// use fidi_pq_probe::{pq_only_provider, Mode};
///
/// # fn main() -> Result<(), fidi_pq_probe::FatalError> {
/// let provider = pq_only_provider(Mode::Pure)?;
/// assert_eq!(provider.kx_groups.len(), 1);
/// # Ok(())
/// # }
/// ```
pub fn pq_only_provider(mode: Mode) -> Result<CryptoProvider, FatalError> {
    let group = mode.group();
    if !group.usable_for_version(rustls::ProtocolVersion::TLSv1_3) {
        return Err(FatalError::NoPostQuantum(format!(
            "{} not usable for TLS 1.3",
            mode.group_name()
        )));
    }
    let mut provider = aws_lc_rs::default_provider();
    provider.kx_groups = vec![group];
    Ok(provider)
}

/// Records what the server presented, without letting certificate problems
/// hide the key exchange verdict. Handshake signatures ARE verified: a server
/// cannot pass without proving possession of its key.
#[derive(Debug)]
struct RecordingVerifier {
    webpki: Arc<WebPkiServerVerifier>,
    provider: Arc<CryptoProvider>,
    cert_check: Mutex<String>,
    scheme: Mutex<Option<SignatureScheme>>,
}

impl ServerCertVerifier for RecordingVerifier {
    fn verify_server_cert(
        &self,
        end_entity: &CertificateDer<'_>,
        intermediates: &[CertificateDer<'_>],
        server_name: &ServerName<'_>,
        ocsp_response: &[u8],
        now: UnixTime,
    ) -> Result<ServerCertVerified, rustls::Error> {
        let outcome = match self.webpki.verify_server_cert(
            end_entity,
            intermediates,
            server_name,
            ocsp_response,
            now,
        ) {
            Ok(_) => "valid".to_string(),
            Err(e) => format!("invalid: {e}"),
        };
        *self.cert_check.lock().unwrap() = outcome;
        // The probe measures key exchange, so an expired or self-signed chain
        // is recorded in cert_check instead of aborting the handshake.
        Ok(ServerCertVerified::assertion())
    }

    fn verify_tls12_signature(
        &self,
        _message: &[u8],
        _cert: &CertificateDer<'_>,
        _dss: &DigitallySignedStruct,
    ) -> Result<HandshakeSignatureValid, rustls::Error> {
        // The client offers TLS 1.3 only; reaching this is a protocol error.
        Err(rustls::Error::PeerIncompatible(
            rustls::PeerIncompatible::Tls12NotOffered,
        ))
    }

    fn verify_tls13_signature(
        &self,
        message: &[u8],
        cert: &CertificateDer<'_>,
        dss: &DigitallySignedStruct,
    ) -> Result<HandshakeSignatureValid, rustls::Error> {
        *self.scheme.lock().unwrap() = Some(dss.scheme);
        rustls::crypto::verify_tls13_signature(
            message,
            cert,
            dss,
            &self.provider.signature_verification_algorithms,
        )
    }

    fn supported_verify_schemes(&self) -> Vec<SignatureScheme> {
        self.provider
            .signature_verification_algorithms
            .supported_schemes()
    }
}

/// Splits `host` or `host:port`. The port is 443 when none is given.
///
/// # Examples
///
/// ```
/// use fidi_pq_probe::split_host_port;
///
/// assert_eq!(split_host_port("qimono.online"), ("qimono.online".to_string(), 443));
/// assert_eq!(split_host_port("localhost:8443"), ("localhost".to_string(), 8443));
/// ```
pub fn split_host_port(entry: &str) -> (String, u16) {
    if let Some((h, p)) = entry.rsplit_once(':') {
        if let Ok(port) = p.parse::<u16>() {
            return (h.to_string(), port);
        }
    }
    (entry.to_string(), 443)
}

/// Reads a hosts file: one host per line, `#` starts a comment, blank lines
/// are ignored.
///
/// # Examples
///
/// ```
/// use fidi_pq_probe::parse_hosts;
///
/// let hosts = parse_hosts("# ours\nqimono.online\n\ngithub.com  # code\n");
/// assert_eq!(hosts, ["qimono.online", "github.com"]);
/// ```
pub fn parse_hosts(text: &str) -> Vec<String> {
    text.lines()
        .map(|l| l.split('#').next().unwrap_or("").trim())
        .filter(|l| !l.is_empty())
        .map(str::to_string)
        .collect()
}

fn rustls_error(e: &io::Error) -> Option<&rustls::Error> {
    e.get_ref()
        .and_then(|inner| inner.downcast_ref::<rustls::Error>())
}

/// Turn a failed handshake into a verdict.
fn classify(e: &io::Error) -> (Status, String) {
    if let Some(err) = rustls_error(e) {
        return match err {
            rustls::Error::AlertReceived(alert) => match alert {
                AlertDescription::HandshakeFailure
                | AlertDescription::IllegalParameter
                | AlertDescription::InsufficientSecurity
                | AlertDescription::ProtocolVersion => (
                    Status::Classical,
                    format!("refused a post-quantum-only offer ({alert:?})"),
                ),
                other => (Status::Down, format!("alert {other:?}")),
            },
            rustls::Error::PeerIncompatible(why) => (
                Status::Classical,
                format!("refused a post-quantum-only offer ({why:?})"),
            ),
            other => (Status::Down, format!("tls error: {other}")),
        };
    }
    match e.kind() {
        io::ErrorKind::TimedOut | io::ErrorKind::WouldBlock => (Status::Down, "timeout".into()),
        io::ErrorKind::ConnectionReset => {
            (Status::Down, "connection reset during handshake".into())
        }
        io::ErrorKind::UnexpectedEof => (Status::Down, "connection closed during handshake".into()),
        _ => (Status::Down, format!("no TLS handshake ({e})")),
    }
}

fn connect(host: &str, port: u16, timeout: Duration) -> io::Result<TcpStream> {
    let mut last = io::Error::new(io::ErrorKind::NotFound, "no address");
    for addr in (host, port).to_socket_addrs()? {
        match TcpStream::connect_timeout(&addr, timeout) {
            Ok(s) => {
                s.set_read_timeout(Some(timeout))?;
                s.set_write_timeout(Some(timeout))?;
                return Ok(s);
            }
            Err(e) => last = e,
        }
    }
    Err(last)
}

/// Probes one host with an offer that holds only `mode`'s group.
///
/// Network trouble is a result, [`Status::Down`], and never an error. Pass
/// `roots` to check certificates against your own authorities, or `None` for
/// Mozilla's. A bad certificate is recorded in
/// [`cert_check`](ProbeResult::cert_check) and does not change the verdict,
/// which is about the key exchange.
///
/// # Errors
///
/// - [`FatalError::NoPostQuantum`] if this build cannot make the offer.
/// - [`FatalError::Usage`] if `roots` is empty, so no verifier can be built.
pub fn probe(
    entry: &str,
    mode: Mode,
    timeout: Duration,
    roots: Option<RootCertStore>,
) -> Result<ProbeResult, FatalError> {
    let (host, port) = split_host_port(entry);
    let provider = Arc::new(pq_only_provider(mode)?);
    let roots = Arc::new(roots.unwrap_or_else(|| RootCertStore {
        roots: webpki_roots::TLS_SERVER_ROOTS.to_vec(),
    }));
    let webpki = WebPkiServerVerifier::builder_with_provider(roots, provider.clone())
        .build()
        .map_err(|e| FatalError::Usage(format!("verifier: {e}")))?;
    let verifier = Arc::new(RecordingVerifier {
        webpki,
        provider: provider.clone(),
        cert_check: Mutex::new(String::new()),
        scheme: Mutex::new(None),
    });
    let config = ClientConfig::builder_with_provider(provider)
        .with_protocol_versions(&[&rustls::version::TLS13])
        .map_err(|e| FatalError::NoPostQuantum(e.to_string()))?
        .dangerous()
        .with_custom_certificate_verifier(verifier.clone())
        .with_no_client_auth();

    let mut result = ProbeResult {
        host: entry.to_string(),
        status: Status::Down,
        group: String::new(),
        signature: String::new(),
        detail: String::new(),
        mode,
        handshake_ms: None,
        cert_check: String::new(),
    };

    let name = match ServerName::try_from(host.clone()) {
        Ok(n) => n,
        Err(e) => {
            result.detail = format!("bad host name ({e})");
            return Ok(result);
        }
    };

    let started = Instant::now();
    let mut sock = match connect(&host, port, timeout) {
        Ok(s) => s,
        Err(e) => {
            result.detail = match e.kind() {
                io::ErrorKind::TimedOut => "timeout".into(),
                _ => format!("no TCP connection ({e})"),
            };
            return Ok(result);
        }
    };
    let mut conn = ClientConnection::new(Arc::new(config), name)
        .map_err(|e| FatalError::NoPostQuantum(e.to_string()))?;

    let outcome = (|| -> io::Result<()> {
        while conn.is_handshaking() {
            conn.complete_io(&mut sock)?;
        }
        Ok(())
    })();

    result.cert_check = verifier.cert_check.lock().unwrap().clone();
    if let Some(s) = *verifier.scheme.lock().unwrap() {
        result.signature = format!("{s:?}");
    }

    match outcome {
        Ok(()) => {
            result.handshake_ms = Some(started.elapsed().as_millis());
            let negotiated = conn
                .negotiated_key_exchange_group()
                .map(|g| format!("{:?}", g.name()));
            match negotiated {
                Some(g) if g == mode.group_name() => {
                    result.status = Status::Pq;
                    result.group = g;
                }
                other => {
                    // Cannot happen with a one-group offer; if it does, it is
                    // not a pass (fail fast, never trust an unexpected group).
                    result.status = Status::Down;
                    result.detail = format!("unexpected group {other:?}");
                }
            }
            conn.send_close_notify();
            let _ = conn.complete_io(&mut sock);
        }
        Err(e) => {
            let (status, detail) = classify(&e);
            result.status = status;
            result.detail = detail;
        }
    }
    Ok(result)
}

/// The first line of the CSV file, matching [`csv_line`].
pub const CSV_HEADER: &str =
    "host,status,group,signature,detail,tested_at,mode,handshake_ms,cert_check";

fn csv_escape(s: &str) -> String {
    if s.contains(',') || s.contains('"') || s.contains('\n') {
        format!("\"{}\"", s.replace('"', "\"\""))
    } else {
        s.to_string()
    }
}

/// One result as a CSV line, without the line break.
///
/// The first six columns are exactly the Guile probe's CSV; the rest are new.
pub fn csv_line(r: &ProbeResult, stamp: &str) -> String {
    [
        r.host.as_str(),
        &r.status.to_string(),
        &r.group,
        &r.signature,
        &r.detail,
        stamp,
        r.mode.as_str(),
        &r.handshake_ms.map(|m| m.to_string()).unwrap_or_default(),
        &r.cert_check,
    ]
    .iter()
    .map(|s| csv_escape(s))
    .collect::<Vec<_>>()
    .join(",")
}

/// Markdown report, same structure as the Guile probe's.
pub fn whitelist_markdown(results: &[ProbeResult], mode: Mode, stamp: &str) -> String {
    let pick = |st: Status| {
        results
            .iter()
            .filter(move |r| r.status == st)
            .collect::<Vec<_>>()
    };
    let table = |rs: &[&ProbeResult]| {
        let mut t =
            String::from("| Host | Key exchange | Certificate signature |\n|---|---|---|\n");
        for r in rs {
            let kx = if r.group.is_empty() {
                "classical only"
            } else {
                &r.group
            };
            let sig = if r.signature.is_empty() {
                "-"
            } else {
                &r.signature
            };
            t.push_str(&format!("| {} | {} | {} |\n", r.host, kx, sig));
        }
        t
    };
    let (pq, cl, dn) = (
        pick(Status::Pq),
        pick(Status::Classical),
        pick(Status::Down),
    );
    let tested = pq.len() + cl.len();
    let pct = (100 * pq.len() + tested / 2)
        .checked_div(tested)
        .unwrap_or(0);
    let mut s = String::new();
    s.push_str("# Post-quantum whitelist (Qimono (TM) PQ lab)\n\n");
    s.push_str(&format!(
        "Probed {stamp} with fidi-pq-probe (Rust, rustls). A client offered only `{}` ({} mode).\n\n",
        mode.group_name(),
        mode.as_str()
    ));
    s.push_str(&format!(
        "**{} of {} reachable hosts ({}%) completed a post-quantum-only handshake.**\n\n",
        pq.len(),
        tested,
        pct
    ));
    s.push_str("## Whitelist: post-quantum key exchange\n\n");
    s.push_str(&table(&pq));
    s.push_str("\n## Refused a post-quantum-only client\n\n");
    s.push_str(&table(&cl));
    if !dn.is_empty() {
        s.push_str("\n## Not reachable during the probe\n\n");
        for r in &dn {
            s.push_str(&format!("- {} ({})\n", r.host, r.detail));
        }
    }
    s.push_str(
        "\nKey exchange protects secrecy against harvest-now-decrypt-later. The certificate\n\
         signature column is authentication, still classical on the public web until\n\
         post-quantum certificates (Merkle Tree Certificates) ship.\n",
    );
    s
}

/// UTC timestamp like `2026-12-13T22:15:00Z`, without a date crate.
///
/// A time before 1970 gives the first second of 1970.
///
/// # Examples
///
/// ```
/// use fidi_pq_probe::utc_stamp;
/// use std::time::{Duration, UNIX_EPOCH};
///
/// let one_day = Duration::from_secs(86_400);
/// assert_eq!(utc_stamp(UNIX_EPOCH + one_day), "1970-01-02T00:00:00Z");
/// ```
pub fn utc_stamp(t: SystemTime) -> String {
    let secs = t
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0) as i64;
    let (days, rem) = (secs.div_euclid(86_400), secs.rem_euclid(86_400));
    // Civil-from-days (proleptic Gregorian), Howard Hinnant's algorithm.
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = yoe + era * 400 + if m <= 2 { 1 } else { 0 };
    format!(
        "{y:04}-{m:02}-{d:02}T{:02}:{:02}:{:02}Z",
        rem / 3600,
        rem % 3600 / 60,
        rem % 60
    )
}

// ---------------------------------------------------------------------------
// Prometheus text exposition (node_exporter textfile collector).
//
// The probe runs once a week and exits, so Prometheus cannot scrape it
// directly. Instead it leaves a `.prom` file in node_exporter's textfile
// directory; node_exporter republishes the numbers on every scrape and
// Prometheus keeps the weekly history (lab/grafana/README.md).
// ---------------------------------------------------------------------------

/// Name of the file `--prom-dir` writes. One file per producer is the
/// textfile collector convention.
pub const PROM_FILE: &str = "fidi_pq_probe.prom";

/// Numeric code of a status for `fidi_pq_host_state`, chosen so a Grafana
/// state timeline reads bottom to top: down < classical < post-quantum.
pub fn status_code(s: Status) -> u8 {
    match s {
        Status::Down => 0,
        Status::Classical => 1,
        Status::Pq => 2,
    }
}

/// Escapes a label value: backslash, double quote and newline, as the
/// exposition format requires. Without it, a strange host name could break
/// the whole file.
///
/// # Examples
///
/// ```
/// use fidi_pq_probe::prom_label;
///
/// assert_eq!(prom_label(r#"say "hi""#), r#"say \"hi\""#);
/// ```
pub fn prom_label(v: &str) -> String {
    v.replace('\\', "\\\\")
        .replace('"', "\\\"")
        .replace('\n', "\\n")
}

/// Render the results of one or more modes as Prometheus text format.
///
/// Every status count is written, zeros included, so Grafana shows 0
/// instead of "No data" for a mode where nobody passes (pure mode today).
pub fn prometheus_text(runs: &[(Mode, Vec<ProbeResult>)], unix_secs: u64) -> String {
    let mut s = String::new();
    let mut family = |name: &str, help: &str, lines: Vec<String>| {
        s.push_str(&format!("# HELP {name} {help}\n# TYPE {name} gauge\n"));
        for l in lines {
            s.push_str(&l);
            s.push('\n');
        }
    };

    let mut state = Vec::new();
    let mut hs = Vec::new();
    let mut counts = Vec::new();
    let mut last = Vec::new();
    for (mode, results) in runs {
        let m = mode.as_str();
        for r in results {
            let h = prom_label(&r.host);
            state.push(format!(
                "fidi_pq_host_state{{host=\"{h}\",mode=\"{m}\"}} {}",
                status_code(r.status)
            ));
            if let (Status::Pq, Some(ms)) = (r.status, r.handshake_ms) {
                hs.push(format!(
                    "fidi_pq_handshake_seconds{{host=\"{h}\",mode=\"{m}\"}} {:.3}",
                    ms as f64 / 1000.0
                ));
            }
        }
        for st in [Status::Pq, Status::Classical, Status::Down] {
            let n = results.iter().filter(|r| r.status == st).count();
            counts.push(format!("fidi_pq_hosts{{mode=\"{m}\",status=\"{st}\"}} {n}"));
        }
        last.push(format!(
            "fidi_pq_last_run_timestamp_seconds{{mode=\"{m}\",group=\"{}\"}} {unix_secs}",
            mode.group_name()
        ));
    }
    family(
        "fidi_pq_host_state",
        "Result per host in the last run: 0 down, 1 classical (refused a post-quantum-only offer), 2 post-quantum.",
        state,
    );
    family(
        "fidi_pq_hosts",
        "Number of probed hosts per status in the last run.",
        counts,
    );
    family(
        "fidi_pq_handshake_seconds",
        "Duration of the post-quantum TLS handshake, for hosts that passed.",
        hs,
    );
    family(
        "fidi_pq_last_run_timestamp_seconds",
        "Unix time of the last probe run; the group label is the only key exchange offered.",
        last,
    );
    s
}

/// Writes [`PROM_FILE`] into `dir` atomically and returns its path.
///
/// It writes a temporary file, then renames it: node_exporter may read the
/// directory at any moment and must never see half a file.
///
/// # Errors
///
/// [`FatalError::Io`] if `dir` cannot be created or the file cannot be written.
pub fn write_prometheus_file(
    dir: &std::path::Path,
    runs: &[(Mode, Vec<ProbeResult>)],
) -> Result<std::path::PathBuf, FatalError> {
    std::fs::create_dir_all(dir)?;
    let secs = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0);
    let tmp = dir.join(format!(".{PROM_FILE}.{}", std::process::id()));
    let dst = dir.join(PROM_FILE);
    std::fs::write(&tmp, prometheus_text(runs, secs))?;
    std::fs::rename(&tmp, &dst)?;
    Ok(dst)
}

/// Probes every host and writes the CSV and Markdown files into `out_dir`.
///
/// Prints one line for each host as it goes. The file names come from
/// [`Mode::file_stem`].
///
/// # Errors
///
/// - Any error of [`probe`], which stops the run at that host.
/// - [`FatalError::Io`] if the files cannot be written.
pub fn run(
    hosts: &[String],
    mode: Mode,
    timeout: Duration,
    out_dir: &std::path::Path,
) -> Result<Vec<ProbeResult>, FatalError> {
    std::fs::create_dir_all(out_dir)?;
    let stamp = utc_stamp(SystemTime::now());
    let mut results = Vec::with_capacity(hosts.len());
    let stdout = io::stdout();
    for h in hosts {
        let r = probe(h, mode, timeout, None)?;
        writeln!(stdout.lock(), "{:<10} {}", r.status.to_string(), r.host)?;
        results.push(r);
    }
    let (csv_name, md_name) = mode.file_stem();
    let mut csv = String::from(CSV_HEADER);
    csv.push('\n');
    for r in &results {
        csv.push_str(&csv_line(r, &stamp));
        csv.push('\n');
    }
    std::fs::write(out_dir.join(csv_name), csv)?;
    std::fs::write(
        out_dir.join(md_name),
        whitelist_markdown(&results, mode, &stamp),
    )?;
    Ok(results)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hosts_file_parsing() {
        let t = "# comment\nqimono.online\n\n  github.com  # code\nexample.org:8443\n";
        assert_eq!(
            parse_hosts(t),
            vec!["qimono.online", "github.com", "example.org:8443"]
        );
    }

    #[test]
    fn host_port_split() {
        assert_eq!(split_host_port("a.b"), ("a.b".into(), 443));
        assert_eq!(split_host_port("a.b:8443"), ("a.b".into(), 8443));
    }

    #[test]
    fn provider_offers_exactly_one_post_quantum_group() {
        for mode in [Mode::Hybrid, Mode::Pure] {
            let p = pq_only_provider(mode).unwrap();
            assert_eq!(p.kx_groups.len(), 1);
            assert_eq!(format!("{:?}", p.kx_groups[0].name()), mode.group_name());
        }
    }

    #[test]
    fn csv_keeps_guile_columns_first() {
        assert!(CSV_HEADER.starts_with("host,status,group,signature,detail,tested_at"));
        let r = ProbeResult {
            host: "h".into(),
            status: Status::Classical,
            group: String::new(),
            signature: String::new(),
            detail: "a, b".into(),
            mode: Mode::Hybrid,
            handshake_ms: None,
            cert_check: String::new(),
        };
        assert_eq!(csv_line(&r, "T"), "h,classical,,,\"a, b\",T,hybrid,,");
    }

    fn result(host: &str, status: Status, ms: Option<u128>) -> ProbeResult {
        ProbeResult {
            host: host.into(),
            status,
            group: String::new(),
            signature: String::new(),
            detail: String::new(),
            mode: Mode::Hybrid,
            handshake_ms: ms,
            cert_check: String::new(),
        }
    }

    #[test]
    fn prometheus_text_has_every_family_and_zero_counts() {
        let runs = vec![
            (
                Mode::Hybrid,
                vec![
                    result("a.example", Status::Pq, Some(1234)),
                    result("b.example", Status::Classical, None),
                ],
            ),
            (
                Mode::Pure,
                vec![result("a.example", Status::Classical, None)],
            ),
        ];
        let t = prometheus_text(&runs, 1_797_200_130);
        for line in [
            "# TYPE fidi_pq_host_state gauge",
            "fidi_pq_host_state{host=\"a.example\",mode=\"hybrid\"} 2",
            "fidi_pq_host_state{host=\"b.example\",mode=\"hybrid\"} 1",
            "fidi_pq_host_state{host=\"a.example\",mode=\"pure\"} 1",
            "fidi_pq_hosts{mode=\"hybrid\",status=\"pq\"} 1",
            "fidi_pq_hosts{mode=\"hybrid\",status=\"down\"} 0",
            "fidi_pq_hosts{mode=\"pure\",status=\"pq\"} 0",
            "fidi_pq_handshake_seconds{host=\"a.example\",mode=\"hybrid\"} 1.234",
            "fidi_pq_last_run_timestamp_seconds{mode=\"pure\",group=\"MLKEM768\"} 1797200130",
        ] {
            assert!(t.lines().any(|l| l == line), "missing {line:?} in\n{t}");
        }
        // Only hosts that passed have a handshake time.
        assert!(!t.contains("fidi_pq_handshake_seconds{host=\"b.example\""));
        assert!(t.ends_with('\n'));
    }

    #[test]
    fn prometheus_label_escaping() {
        assert_eq!(prom_label("a\"b\\c\nd"), "a\\\"b\\\\c\\nd");
    }

    #[test]
    fn prometheus_file_is_written_whole() {
        let dir = std::env::temp_dir().join(format!("fidi-prom-{}", std::process::id()));
        let path = write_prometheus_file(&dir, &[(Mode::Hybrid, vec![])]).unwrap();
        let text = std::fs::read_to_string(&path).unwrap();
        assert!(text.contains("fidi_pq_hosts{mode=\"hybrid\",status=\"pq\"} 0"));
        let leftovers: Vec<_> = std::fs::read_dir(&dir)
            .unwrap()
            .filter_map(|e| e.ok())
            .filter(|e| e.file_name().to_string_lossy().starts_with('.'))
            .collect();
        assert!(leftovers.is_empty(), "temporary file left behind");
        std::fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn utc_stamp_known_dates() {
        assert_eq!(utc_stamp(UNIX_EPOCH), "1970-01-01T00:00:00Z");
        // 2026-12-13T22:15:30Z
        let t = UNIX_EPOCH + Duration::from_secs(1_797_200_130);
        assert_eq!(utc_stamp(t), "2026-12-13T22:15:30Z");
    }
}
