# Journal

A folder of session logs: what was tried, what worked, what was learned,
where the work stopped. Albert works from several machines (Mac mini,
Windows laptop, soon Ubuntu) and with several agents, and an agent's memory
stays on its machine; the journal is how the next session, on any machine,
finds out where things stand. Decided 2026-12-19 (`docs/plan.md`, D17).

## Rules

- **One file per session**, never one long journal file. A single file
  would grow without end and conflict whenever two branches add to it; one
  new file per session never conflicts.
- **Name: the session's start time, then a short topic**, in Paramaribo
  time (UTC-3): `YYYY-MM-DDTHHMM-topic.md`, for example
  `2026-12-18T2057-windows-wsl-watch.md`. No `:` in the time, because
  Windows does not allow it in file names. Sorting by name sorts by time.
- **Written once.** Later sessions do not rewrite an entry (fixing a mistake
  is fine); they write their own and link back.
- **Link, do not copy.** Lasting how-to knowledge goes into the matching
  page in `docs/` (kept up to date); the entry links to it. Decisions go
  into `docs/plan.md`.
- **End with the HANDOFF block** that AGENTS.md asks for (Task, Completed,
  Files changed, Commands run and results, Decisions, Open questions, Next
  step), so it outlives the chat.
- Write an entry for sessions that reach a milestone or stop halfway; small
  routine changes need none (their commit message is enough).

## Template

```markdown
# YYYY-MM-DD: one-line result

Who, which machine, which agent.

## Result
## Timeline (optional)
## What we learned   (links to docs/ pages)
## Not done

## HANDOFF
- Task:
- Completed:
- Files changed:
- Commands run and results:
- Decisions:
- Open questions:
- Next step:
```
