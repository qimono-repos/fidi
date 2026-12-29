# The memory of the post-quantum probe

FIDI asks a list of public hosts, "do you speak post-quantum yet?". This is where the answers
are kept, so that we can say **who changed, and when**.

```mermaid
flowchart LR
  P["pq-probe, in CI"] --> A["GitHub artifact, deleted after 90 days"]
  A -->|collect| F["history/, one CSV for each day, in git"]
  F -->|load| M[("MongoDB")]
  M --> Q["who changed?"]
  M -. "lost? load again" .-> F
```

**The files are the truth. The database is a copy.** Losing it costs a minute.

## Use it

You need Docker, [Babashka](https://babashka.org), and `gh` for the first line only.

```sh
bb lab/pq-memory/memory.clj collect   # new days from GitHub, into history/
bb lab/pq-memory/memory.clj up        # start MongoDB
bb lab/pq-memory/memory.clj load      # files into the database
bb lab/pq-memory/memory.clj changes   # who changed?
bb lab/pq-memory/memory.clj down      # remove everything but the files
```

An answer looks like this (invented host): `2026-12-21  example.org (hybrid): classical -> pq`

## Delete your first database

```sh
bb lab/pq-memory/memory.clj drop      # scream here
bb lab/pq-memory/memory.clj load      # breathe
```

`drill` does both and compares the two databases. CI runs it with the real results, so we know
that the restore works before the day we need it.

## One document

```json
{ "_id": "example.org|hybrid|2026-12-21T09:17:00Z",
  "host": "example.org", "mode": "hybrid", "status": "pq",
  "at": "2026-12-21T09:17:00Z", "handshake_ms": 41 }
```

The `_id` is made from the host, the mode and the time. Loading the same file twice writes the
same documents, so there are no copies.

## Choices

- **A host that is down gave no answer.** It is left out before comparing, so a server that slept
  for a week does not look like a change.
- **One file for each UTC day:** the first run of that day on `trunk`.
- **No open port.** The container has no network at all. The tools run inside it.
- **Beside FIDI, never inside.** MongoDB's license, the SSPL, is not accepted as free software by
  [Debian or the OSI](https://en.wikipedia.org/wiki/Server_Side_Public_License), so no FIDI package may
  depend on it. This is a lab.
- **Prometheus stays.** The [Grafana lab](../lab/grafana/README.md) draws percentages over time on
  one machine. This keeps each answer, for everybody.

## Follow the trail

- [Post-quantum map](post-quantum-map.md): what the probe asks, and what `pq` means.
- [Hybrid key agreement](hybrid-key-agreement.md): the two modes.
