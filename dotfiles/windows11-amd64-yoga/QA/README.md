# QA — windows11-amd64-yoga (use case)

**Use case:** Windows 11 **x64 (AMD Ryzen)** on the Lenovo Yoga 7 14AHP9 —
parity with [`../../ubuntu-len-yog-AMD64/`](../../ubuntu-len-yog-AMD64/) where
practical, using native PowerShell and winget/`uv` instead of Guix.

**Current state: scaffold / planning.** No installs have been performed by this
pack. The first QA gate verifies the **ground-truth docs and read-only probe**,
not software completeness.

## Qimono Human + AI QA

| Role | Owns | File |
|------|------|------|
| **AI agent** | Evidence (real command output), anti false-victory | [Checklist-agent.md](./Checklist-agent.md) |
| **Human** | elevation, reboots, GUI, approvals, pen/git ticks | [Checklist-User.md](./Checklist-User.md) |

**Mark boxes:** `- [ ]` open · `- [x]` done · or print + pen.

**Victory rule:** documented ≠ done, and installed once ≠ done. A phase passes
only after the human approves the action, the agent records real evidence, a
**fresh** PowerShell still works (R1), and persistence survives reboot (R2)
where relevant.

**Architecture guard:** this pack is **AMD64 only**. If a checklist item would
use ARM64 wheels or `windows11/quantum-win/` bootstrap logic, stop.

Sibling packs:

- [`../../ubuntu-len-yog-AMD64/QA/`](../../ubuntu-len-yog-AMD64/QA/) — Linux x64 on the same chassis.
- [`../../windows11/QA/`](../../windows11/QA/) — separate ARM64 "Yin" host.
