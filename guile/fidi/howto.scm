;;; FIDI: a quantum-ready software suite by Qimono (TM)
;;; Copyright (C) 2026 Albert Gruning
;;; SPDX-License-Identifier: AGPL-3.0-or-later

(define-module (fidi howto)
  #:use-module (ice-9 match)
  #:use-module (srfi srfi-1)
  #:export (%howto-topics
            howto-answer
            howto-topic-list))

;;; Short answers to "how do I ...?" questions about the suite, for the MCP
;;; server (`fidi_howto` tool and `howto` prompt).
;;;
;;; Why: the docs/ pages are long tutorials.  At the keyboard you want the
;;; cheat sheet: the few commands, in order, and a link to the full page.
;;; Each answer here is that cheat sheet; the page in `docs` stays the
;;; source of truth, so when a page changes, its answer here changes too.
;;;
;;; Matching is plain keyword counting, on purpose: the topics are few, and
;;; a model calling the tool can rephrase.  A question that matches nothing
;;; gets the topic list instead of a guess.

(define %howto-topics
  `(((id . "summarize_this_project")
     (title . "FIDI in one page")
     (keywords "summarize" "summary" "summarise" "overview of the project" "what is fidi"
               "about this project" "this project" "tldr")
     (docs . "README.md")
     (answer . "FIDI (Esperanto fidi, \"to trust\") is the quantum-ready libre suite by Qimono (TM): software whose origin and integrity are checked with post-quantum signatures, and whose status you can ask at any time.

Design basis, the Q-day game: assume a quantum computer exists today and everything harvestable is already harvested. Classical cryptography counts for nothing; fail fast, never fall back.

The suite, one monorepo on branch trunk:
- FIDI (Guile): a Guix channel whose packages build only from release tarballs signed with ML-DSA-65+Ed25519, the `fidi check` command, and this MCP server.
- fidi-pq-probe (Rust): tests a list of websites with post-quantum-only TLS and builds the weekly whitelist, with a Prometheus and Grafana report.
- ARANGXU (Python, NumPy and SciPy): lowest-energy arrangements, the H2 ground state with exact diagonalization and VQE.
- ZUMI (ClojureDart on Flutter): the frontend, post-quantum alerts on your wrist. It runs on a Galaxy watch today.

Status: badge level 0, honestly. The verification machinery is real, but the release key has not been generated and nothing is signed yet, so `fidi check` says \"Not yet\" with the reasons.

Where to go next: ask \"how do I get started?\" (getting-started) or \"how do I debug the frontend?\" (debug-frontend). Plans and decisions: wiki/plan.md; tasks: Linear, initiative FIDI."))

    ((id . "getting-started")
     (title . "Getting started with FIDI")
     (keywords "getting started" "get started" "start" "begin" "overview" "new here"
               "rust" "probe" "pq-probe" "whitelist" "hosts" "websites" "web pages" "sites")
     (docs . "rust/pq-probe/README.md")
     (answer . "FIDI checks two things: whether its own packages are quantum-ready (releases signed with ML-DSA), and whether the websites we depend on speak post-quantum TLS.

1. Shell with every dependency (Guile, Rust, Python):
   guix shell -m manifest.scm

2. The Rust part, fidi-pq-probe: it opens a TLS 1.3 handshake to each site that offers only a post-quantum key exchange, so nothing can fall back to classical.
   cd rust
   cargo build --release
   target/release/fidi-pq-probe --mode both ../lab/pq-probe-hosts.txt out/
   Read out/pq-whitelist.md (hybrid X25519MLKEM768) and out/pq-whitelist-pure.md (pure MLKEM768); the CSVs beside them have the details.
   pq = on the whitelist, classical = refused the post-quantum offer, down = no answer (not a verdict).

3. The web page list: lab/pq-probe-hosts.txt, one host per line, grouped by why we care. Add a site there and run the probe again. CI probes the list every Monday; for the weekly Grafana report run lab/grafana/scripts/weekly-probe.sh.

4. Checks:
   cd rust && cargo test     (real TLS servers on 127.0.0.1, no network needed)
   bin/fidi check            (the suite's own badge status; says \"Not yet\", with reasons, until the first signed release)

Next, the frontend: to debug ZUMI on real hardware, a Galaxy watch, ask \"how do I debug the frontend?\" (topic debug-frontend)."))

    ((id . "debug-frontend")
     (title . "Debug the frontend (ZUMI) on the watch, with live reload")
     (keywords "debug" "frontend" "zumi" "reload" "hot reload" "live reload"
               "run the app" "baza" "flutter" "vscode" "vs code")
     (docs . "wiki/watch-debug-live-reload.md")
     (answer . "Try it on your Android watch: ZUMI is the frontend.

Shell first: `cd android && nix develop` (on the ARM laptop: `qdev`).

0. Pair. On the watch: Developer options, Wireless debugging, Pair new device. Then:
   adb pair <watch-ip>:<pairing-port> <code>
   adb connect <watch-ip>:<connect-port>
   adb devices -l

1. Debug, in baza/:
   clojure -M:cljd compile
   flutter run -d <watch-ip>:<connect-port>
   Or one watcher that reloads on save:
   clojure -M:cljd flutter -d <watch-ip>:<connect-port>

2. Live reload: change the string in baza/src/qimono/baza.cljd,
   (m/Text \"Say Hello to Qimono\" ...). After a hand-started `flutter run`,
   compile again and press r (hot reload) or R (hot restart).

3. VS Code, from inside the shell, in baza/:
   code --profile ZUMI .

Another machine installed the app last? `adb uninstall com.example.cljd_baza` first."))

    ((id . "pair-watch")
     (title . "Pair a Wear OS watch for development")
     (keywords "pair" "pairing" "adb" "connect" "wireless" "watch offline" "galaxy watch")
     (docs . "wiki/pair-wear-os-watch.md")
     (answer . "On the watch: Settings, Developer options, ADB debugging on, Wireless debugging on, Pair new device (keep that screen open: the code dies with it).

   adb pair <watch-ip>:<pairing-port> <code>
   adb connect <watch-ip>:<connect-port>
   adb devices -l

Pairing port and connect port are different numbers. Same Wi-Fi is not enough: the two must reach each other (a phone hotspot works). `offline`: turn Wireless debugging off and on, then `adb disconnect <ip>:<port>`.

It does not connect? Follow skills/watch-connect/SKILL.md: its program finds the cause and gives one next step."))

    ((id . "quantum-ready")
     (title . "Check whether the suite is quantum-ready")
     (keywords "quantum-ready" "quantum ready" "badge" "signature" "signed" "ml-dsa" "fidi check" "verify")
     (docs . "Qimono-quantum-ready-badge.md")
     (answer . "Run `bin/fidi check` (or `--json`), or ask this server with the `fidi_is_quantum_ready` tool. The answer is computed, never a constant: level 1 needs every release signed with the pinned ML-DSA-65+Ed25519 key and verified by a post-quantum sq inside the Guix build. Today it says \"Not yet\", with the reasons."))

    ((id . "run-tests")
     (title . "Run the test suites")
     (keywords "test" "tests" "ci" "cargo" "unittest" "smoke")
     (docs . "AGENTS.md")
     (answer . "Enter the shell with every dependency: `guix shell -m manifest.scm`. Then:
   cd rust && cargo test
   guile -L guile tests/test-mcp.scm
   guile -L guile tests/sq-pqc-smoke.scm   (needs a post-quantum sq)
   cd arangxu && python3 -m unittest discover -s tests
Say exactly what ran, and what could not."))

    ((id . "set-up-machine")
     (title . "Set up a new machine for FIDI and ZUMI")
     (keywords "setup" "set up" "install" "new machine" "windows" "wsl" "mac" "ubuntu" "nix" "guix")
     (docs . "wiki/wsl-arch-setup.md")
     (answer . "Plan disk and swap first: wiki/machine-budget.md (about 40 GB free, RAM plus swap at least 16 GB).
- Mac: `cd android && nix develop`.
- Windows: Arch on WSL2 with Nix and Guix, wiki/wsl-arch-setup.md (native fallback: wiki/windows-zumi-setup.md).
- Then wiki/bootstrap-clojuredart.md, from an empty folder to the app on the watch."))))

(define (normalize text)
  (string-downcase (string-map (lambda (c) (if (char-alphabetic? c) c (if (char-numeric? c) c #\space)))
                               text)))

(define (padded text)
  ;; Spaces around the text, so " test " does not match inside "latest".
  (string-append " " (normalize text) " "))

(define (score topic question)
  (let ((q (padded question)))
    (count (lambda (kw) (string-contains q (padded kw)))
           (cons (assq-ref topic 'id) (assq-ref topic 'keywords)))))

(define (howto-topic-list)
  (string-append
   "FIDI how-to topics. Ask about one of them:\n"
   (string-join (map (lambda (t) (format #f "- ~a: ~a" (assq-ref t 'id) (assq-ref t 'title)))
                     %howto-topics)
                "\n")))

(define (howto-answer question)
  "Return two values: the answer text for QUESTION, and the matched topic id
or #f.  An empty or unmatched question gets the topic list."
  (let* ((scored (if (and (string? question) (not (string-null? (string-trim-both question))))
                     (map (lambda (t) (cons (score t question) t)) %howto-topics)
                     '()))
         (best (fold (lambda (s acc) (if (> (car s) (car acc)) s acc)) '(0 . #f) scored)))
    (match best
      ((0 . _) (values (howto-topic-list) #f))
      ((_ . topic)
       (values (format #f "~a\n\n~a\n\nFull guide: ~a"
                       (assq-ref topic 'title) (assq-ref topic 'answer) (assq-ref topic 'docs))
               (assq-ref topic 'id))))))
