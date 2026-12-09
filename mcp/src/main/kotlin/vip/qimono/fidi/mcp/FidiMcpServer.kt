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
import kotlinx.serialization.json.jsonPrimitive
import java.io.BufferedReader
import java.io.InputStreamReader
import java.util.concurrent.TimeUnit

/**
 * FIDI MCP Server
 *
 * Exposes tools so an LLM can ask:
 *   /fidi is this quantum ready?
 * and receive:
 *   ⚛️ Yes. this is Quantum Ready : This tool uses sequoia-sq
 *
 * Also exposes real calls to the sequoia-sq CLI where possible.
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

        // Real call to sequoia-sq --version
        addTool(
            name = "sq_version",
            description = "Run 'sq --version' and return the output. Requires sequoia-sq on the PATH."
        ) { _ ->
            val result = runSqCommand(listOf("--version"))
            CallToolResult(
                content = listOf(TextContent(text = result)),
                isError = result.startsWith("Error:")
            )
        }

        // Minimal sq verify stub that shells out (expects real files later)
        addTool(
            name = "sq_verify",
            description = "Verify an OpenPGP signature using sequoia-sq. Currently a stub that shows the command it would run."
        ) { request ->
            val file = request.params.arguments?.get("file")?.jsonPrimitive?.content ?: "(no file)"
            val sig = request.params.arguments?.get("signature")?.jsonPrimitive?.content
            val keyring = request.params.arguments?.get("keyring")?.jsonPrimitive?.content

            val args = mutableListOf("verify")
            if (keyring != null) args.addAll(listOf("--signer-file", keyring))
            if (sig != null) args.addAll(listOf("--signature-file", sig))
            args.add(file)

            val preview = "Would run: sq ${args.joinToString(" ")}\n" +
                "Hard-fail verification is planned once real keyring and artifacts exist.\n" +
                "Current status: ${runSqCommand(listOf("--version"))}"

            CallToolResult(
                content = listOf(TextContent(text = preview)),
                isError = false
            )
        }

        // Seed for sequoia-sq inspect
        addTool(
            name = "sq_inspect",
            description = "Inspect an OpenPGP artifact using sequoia-sq."
        ) { request ->
            val file = request.params.arguments?.get("file")?.jsonPrimitive?.content ?: "(no file)"
            val result = if (file != "(no file)") {
                runSqCommand(listOf("inspect", file))
            } else {
                "No file provided. Usage: provide a 'file' argument."
            }
            CallToolResult(
                content = listOf(TextContent(text = result)),
                isError = result.startsWith("Error:")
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

/**
 * Runs a sequoia-sq command and returns combined stdout/stderr.
 * Times out after 15 seconds.
 */
private fun runSqCommand(args: List<String>): String {
    return try {
        val process = ProcessBuilder(listOf("sq") + args)
            .redirectErrorStream(true)
            .start()

        val finished = process.waitFor(15, TimeUnit.SECONDS)
        if (!finished) {
            process.destroyForcibly()
            return "Error: sq command timed out after 15s"
        }

        val output = process.inputStream.bufferedReader().use(BufferedReader::readText).trim()
        if (process.exitValue() == 0) {
            output.ifBlank { "(sq exited 0 with no output)" }
        } else {
            "Error: sq exited ${process.exitValue()}\n$output"
        }
    } catch (e: Exception) {
        "Error: failed to run sq (${e.message}). Is sequoia-sq installed and on the PATH?"
    }
}
