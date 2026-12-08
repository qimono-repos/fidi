# FIDI MCP Server (Kotlin)

Official Kotlin MCP SDK server that makes FIDI agent-reachable.

## Tools exposed

| Tool | Purpose |
|------|---------|
| `fidi_is_quantum_ready` | Answers “is this quantum ready?” with the status string |
| `sq_verify` | Seed for `sequoia-sq verify` (hard-fail path) |
| `sq_inspect` | Seed for `sequoia-sq inspect` |
| `sq_version` | Reports which Sequoia CLI is in use |

## Run (STDIO — typical for Claude Desktop / Cursor / etc.)

```bash
./gradlew run
```

Or build a fat jar later and launch it as the MCP server command.

## How an LLM uses it

User (or agent) says something like:

> /fidi is this quantum ready?

The client discovers the tool `fidi_is_quantum_ready`, calls it, and receives:

> ⚛️ Yes. this is Quantum Ready : This tool uses sequoia-sq

## MCP in one sentence

MCP is a standard way for an LLM to discover and call tools (functions) that a server exposes. The server can be local (stdio) or remote (HTTP).

## Next steps

- Wire real `ProcessBuilder` calls to `sq` once the binary is on the PATH.
- Add input schemas (JSON Schema) for the tools so clients know the arguments.
- Optionally add a Streamable HTTP transport for remote use.
