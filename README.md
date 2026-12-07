![FIDI Logo](fidi-logo.png)
# FIDI — A quantum-ready software suite by Qimono

**A Guix package suite with Sequoia-backed signature validation and an MCP interface.**

FIDI brings together a suite of Guix packages whose software signatures can be validated through Sequoia. Its validation process checks the packages included in the suite and succeeds only when every included package has a valid Sequoia signature.

FIDI also exposes this capability through an MCP server, allowing users and AI agents to ask whether the package suite is quantum-ready, trigger the validation, and receive the result in natural language.

## About the name

FIDI takes its name from the Esperanto verb **fidi**, meaning **to trust**, **to rely on**, or **to have confidence in**.

Esperanto infinitive verbs end in `-i`:

- **fid-**: the root associated with trust
- **-i**: the infinitive ending
- **fidi**: to trust

FIDI names an action rather than an abstract concept. Trust is something the suite puts into practice through verifiable package signatures.

## The FIDI claim

Unlike names that describe a particular algorithm or implementation, FIDI describes the claim behind the suite:

**Software whose origin and integrity are validated for quantum-readiness, and whose status can be checked at any time.**

FIDI makes that claim operational. Its validation script checks the Sequoia signatures of the packages included in the suite. Validation succeeds only when every included package passes the signature requirement.

The same check is available through FIDI's Model Context Protocol (MCP) interface. Users and AI agents can ask whether the package suite is quantum-ready; FIDI performs the validation and communicates the result in natural language.

## Sequoia-backed validation

FIDI uses Sequoia's OpenPGP signature-verification tooling as the foundation of its package validation workflow.

The validation process applies a clear rule across the suite: every included package must have a valid Sequoia signature. The suite's validation succeeds only when that requirement is met.

This makes signature verification part of the package ecosystem rather than a separate manual task.

FIDI is an independent Qimono project that uses Sequoia tooling.

## Guix and a declarative package suite

FIDI is built around a suite of Guix packages.

Guix provides the declarative package-management foundation, while FIDI adds a shared validation workflow and an MCP interface for querying the suite's quantum-readiness status.

The result is a package suite that can be inspected and checked consistently, whether the validation is initiated directly or requested through an AI assistant.

## The FIDI MCP

FIDI exposes its validation capability through the Model Context Protocol (MCP).

An MCP-compatible assistant can ask FIDI about the suite's quantum-readiness status. FIDI runs the package validation and returns the result in natural language.

This connects a concrete verification process with an interface designed for both people and AI agents.

## FIDI — by Qimono

FIDI is part of the Qimono ecosystem.

**Trust, made verifiable.**