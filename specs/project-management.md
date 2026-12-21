# Project management without Jira bureaucracy

FIDI has two kinds of truth, kept apart on purpose:

- **What and why** lives in git: `specs/` (behaviour, acceptance criteria) and
  `wiki/` (decisions, policies). Changing it is a reviewed diff.
- **When and in what order** lives in the tracker. Re-prioritising never
  edits a spec, so plans can change every day without rewriting documents.

## Linear (the tracker today)

Workspace: **Qimono Workspace**, team key **QIM**.

- **Initiative FIDI** groups the suite: Initiative FIDI > projects (ZUMI,
  later FIDI core, ARANGXU) > milestones (M0..M4) > issues.
- **GitHub:** the Linear app is installed on the whole `qimono-repos`
  organization; `qimono-repos/fidi` is the default repository for two-way
  issue sync (since 2026-12-15, replacing `qu`).
- **Project per suite member:** "ZUMI" (and later "FIDI core", "ARANGXU").
- **One issue per spec,** titled with the spec ID: `ZUMI-007 ZUMADO,
  emergency mode`. The issue description links the spec file on GitHub; it
  does not copy it.
- **Milestones** in the Linear project mirror M0 to M4 from the spec README.
- **Priority** is Linear's built-in field: Urgent, High, Medium, Low, No
  priority. That is the whole priority system.
- **Statuses:** Backlog, Todo, In Progress, Done, Canceled. "Parked" is
  Backlog with the label `parked` and one comment saying why.
- **Commits close issues:** put the issue key in the commit message or branch
  name (`QIM-12`) and connect the GitHub repo in Linear; Linear moves the
  issue when the commit lands on `trunk`.
- **Cycles** (Linear's sprints) are optional. A week is a natural cycle at
  Qimono (TM): Monday probe, Monday plan.

## Commands you can say to an AI teammate

Short phrases that map to one tracker change. Any Qimono (TM) agent (Claude,
ChatGPT, Gemini, Grok) should treat them as such:

| You say | Tracker change |
|---|---|
| "priority N on ZUMI-007" | set priority: 1 Urgent, 2 High, 3 Medium, 4 Low |
| "park ZUMI-007" | Backlog + label `parked` + a comment with the reason |
| "go back to ZUMI-003" | ZUMI-003 to In Progress; the current issue back to Todo |
| "move ZUMI-007 to M4" | change the issue's milestone |
| "what's next?" | the highest-priority Todo issue in the current milestone |
| "close ZUMI-002" | Done, with the commit or CI run as evidence |

No estimates, story points or ceremonies unless they help. A spec plus a
priority is enough for a team of one human and several AIs.

## Nextcloud (keep it in mind)

Nextcloud offers a kanban board app (**Deck**: boards, stacks, cards, labels,
due dates) on a server Qimono (TM) can host itself. It matters because:

- it fits the local-first, full-governance story sold to clients (the
  hardware store, the lawyer): their projects on their server;
- it can run behind the same post-quantum-only nginx as everything else,
  which a SaaS tracker cannot promise.

Linear stays the tracker for FIDI while it is faster to use and AI agents can
already operate it. Re-evaluate when Nextcloud runs at HQ: the conventions
above (spec IDs in titles, priority 1 to 4, `parked`) map one to one onto
Deck cards, so moving is a migration, not a redesign.
