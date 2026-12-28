# Index: FIDI

Read this first, then open only what you need. How the wiki works: [README](README.md).

## Start

- [README](../README.md) and [AGENTS.md](../AGENTS.md)
- [FIDI plan: decisions and phases](plan.md)

## Trust and releases

- [Threat model: the Q-day game](threat-model-qday.md)
- [Key policy: the Qimono (TM) release key](key-policy.md)
- [Attestations: what they are and how FIDI uses them](attestation.md)
- [Releasing a suite member](release.md)
- [Licensing](licensing.md)
- [How to package a post-quantum `sq` for the FIDI channel](howto-package-sequoia-sq-pqc.md)

## Setting up machines

- [Bootstrap a ClojureDart app on a Wear OS watch, from zero](bootstrap-clojuredart.md)
- [direnv: enter a dev shell by `cd`](direnv-for-cd.md)
- [Disk and swap budget for a work lab](machine-budget.md)
- [Pair a Wear OS watch with the Mac for development](pair-wear-os-watch.md)
- [ZUMI on Windows: from a bare laptop to ClojureDart on the watch](windows-zumi-setup.md)
- [Windows laptop: Arch Linux on WSL2 with Nix and Guix](wsl-arch-setup.md)
- [Pair the watch, debug, and reload a text change](watch-debug-live-reload.md)

## Skills for agents

- [watch-connect](../skills/watch-connect/SKILL.md): connect a watch, with a person as your hands

## Quantum on the watch

- [The Iron Pair](iron-pair.md): a Qiskit result on a watch, what you see and how to run it
- [Looking sideways](looking-sideways.md): how a Hadamard before measuring reveals the relative phase
- [One qubit for each iron](one-qubit-per-iron.md): the simplification behind the Iron Pair

## Ways of working

- [Python scripts with uv](python-scripts-with-uv.md): the script names its own versions, on a laptop and in CI

## Fix records

- [Fix records](fixes/index.md): errors we met, with the cause, the fix and a check

## Proposals

- [Proposals](proposals/README.md)
- [Proposal: a Babashka wrapper around the ZUMI build commands](proposals/babashka-build-wrapper.md)
- [Proposal: badge level 2, quantum-safe in use](proposals/badge-level-2-quantum-safe-in-use.md)
- [Proposal: post-quantum attestation of the channel itself](proposals/channel-pqc-attestation.md)
- [Proposal: the "quantum-capable" label](proposals/label-quantum-capable.md)
- [Proposal: the Qimono (TM) language rule](proposals/language-rule.md)
- [Proposal: the post-quantum-only handshake lab](proposals/pq-only-handshake-lab.md)
- [Proposal: Rust in FIDI (post-quantum probe and simulation core)](proposals/rust-sim-core.md)
- [Spec draft: `sequoia-sq-pqc`](proposals/sequoia-sq-pqc-package.md)

## Elsewhere

- [Journal](journal/README.md): dated session logs.
- [Specs](../specs/README.md): spec-driven work, including ZUMI.
- [ARANGXU](../arangxu/README.md): keeps its own `arangxu/docs/`, because it is a self-contained engine.

## The FIDI group

- [Linear initiative](https://linear.app/qimono-workspace/initiative/fidi-06de30204be3)
- [ARANGXU](../arangxu/README.md)
- [ZUMI](../specs/zumi/README.md)
- [dotfiles](../dotfiles/wiki/index.md)
