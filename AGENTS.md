# AGENTS.md — working on FIDI

This repository is the **quantum-ready libre suite** by Qimono (FIDI = Esperanto *fidi*, “to trust”).

## Core principles

1. **Hard fail** — if the post-quantum signature does not verify, the build/activation must fail.
2. **Declarative** — users should not need extra manual commands. Adding the package or service is enough.
3. **Composable** — expose utilities (e.g. `with-pqc-verified-source`) so other developers can opt into the Qimono quantum-ready badge with minimal effort.
4. **Full CLI** — use the full `sequoia-sq` OpenPGP CLI so future MCP tools can expose its richer command set.
5. **Guix-first** — the primary delivery vehicle is a Guix channel. Other package managers are secondary.

## Current goal

- Use `sequoia-sq` as the verification tool (still hard-fail).
- Ship a working Guix channel skeleton with a custom build phase that calls `sq verify`.
- Provide small Guile utilities users can call to re-verify later.
- Prepare MCP-style tools that expose `sequoia-sq` commands and a high-level “is this quantum ready?” check.

## Key files

- `.guix-channel` — channel metadata
- `.guix/modules/fidi/packages/suite.scm` — main package with verification phase
- `.guix/modules/fidi/packages/utilities.scm` — composable utilities
- `scripts/check-quantum-ready.scm` — simple status script (future MCP tool seed)
- `Qimono-quantum-ready-badge.md` — badge protocol notes
- `README.md` — user-facing docs

## MCP note (for agents and humans)

MCP (Model Context Protocol) lets an LLM call tools. In FIDI we plan one tool per useful `sequoia-sq` subcommand plus a high-level tool:

- Tool: `fidi_is_quantum_ready` → answers “⚛️ Yes. this is Quantum Ready : This tool uses sequoia-sq”
- Other tools will wrap `sq verify`, `sq sign`, `sq inspect`, etc.

The check script is the first concrete seed of that idea.

## Style

- Scheme / Guile for Guix code.
- Prefer the word **utility** over “helper”.
- Clear comments explaining *why* a phase or procedure exists.
- Prefer small, focused modules.

## Kotlin MCP

The MCP server lives in `mcp/` and uses the official Kotlin SDK (`io.modelcontextprotocol:kotlin-sdk-server`).

Primary tool: `fidi_is_quantum_ready`.
Additional seeds: `sq_verify`, `sq_inspect`, `sq_version`.

Prefer extending these tools rather than creating a parallel implementation in another language.
