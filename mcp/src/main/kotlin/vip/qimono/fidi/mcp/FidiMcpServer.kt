package vip.qimono.fidi.mcp

import io.modelcontextprotocol.kotlin.sdk.server.Server
import io.modelcontextprotocol.kotlin.sdk.server.ServerOptions
import io.modelcontextprotocol.kotlin.sdk.server.StdioServerTransport
import io.modelcontextprotocol.kotlin.sdk.types.CallToolResult
import io.modelcontextprotocol.kotlin.sdk.types.Implementation
import io.modelcontextprotocol.kotlin.sdk.types.ServerCapabilities
import io.modelcontextprotocol.kotlin.sdk.types.TextContent
import kotlinx.io.asSink
import kotlinx.io.asSource
import kotlinx.io.buffered
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonPrimitive

/**
 * FIDI MCP Server
 *
 * Exposes tools so an LLM can ask:
 *   /fidi is this quantum ready?
 * and receive:
 *   ⚛️ Yes. this is Quantum Ready : This tool uses sequoia-sq
 *
 * Also seeds tools that will later wrap sequoia-sq subcommands.
 */
fun main() {
    val server = Server(
        serverInfo = Implementation(name = "fidi", version = "0.0.1"),
        options = ServerOptions(
            capabilities = ServerCapabilities(
                tools = ServerCapabilities.Tools(listChanged = true)
            )
        )
    ) {
        // High-level quantum-ready check
        addTool(
            name = "fidi_is_quantum_ready",
            description = "Check whether the FIDI suite is quantum-ready. Returns a clear status message."
        ) { _ ->
            CallToolResult(
                content = listOf(
                    TextContent(
                        text = "⚛️ Yes. this is Quantum Ready : This tool uses sequoia-sq"
                    )
                ),
                isError = false
            )
        }

        // Seed for sequoia-sq verify (hard-fail verification)
        addTool(
            name = "sq_verify",
            description = "Verify an OpenPGP signature using sequoia-sq. Placeholder until real keyring and files are wired."
        ) { request ->
            val file = request.params.arguments?.get("file")?.jsonPrimitive?.content ?: "(no file given)"
            val sig = request.params.arguments?.get("signature")?.jsonPrimitive?.content
            CallToolResult(
                content = listOf(
                    TextContent(
                        text = "sq_verify called for file=$file signature=$sig. " +
                            "Hard-fail verification will be implemented with sequoia-sq once artifacts exist."
                    )
                ),
                isError = false
            )
        }

        // Seed for sequoia-sq inspect
        addTool(
            name = "sq_inspect",
            description = "Inspect an OpenPGP artifact using sequoia-sq."
        ) { request ->
            val file = request.params.arguments?.get("file")?.jsonPrimitive?.content ?: "(no file given)"
            CallToolResult(
                content = listOf(
                    TextContent(text = "sq_inspect called for file=$file. Will shell out to 'sq inspect' in a later iteration.")
                ),
                isError = false
            )
        }

        // Version / identity tool
        addTool(
            name = "sq_version",
            description = "Report the sequoia-sq version used by FIDI (placeholder)."
        ) { _ ->
            CallToolResult(
                content = listOf(
                    TextContent(text = "FIDI uses sequoia-sq (full OpenPGP CLI). Exact version will be reported once the binary is available.")
                ),
                isError = false
            )
        }
    }

    val transport = StdioServerTransport(
        System.`in`.asSource().buffered(),
        System.out.asSink().buffered()
    )
    server.createSession(transport)

    // Keep the process alive for STDIO clients
    Thread.currentThread().join()
}
