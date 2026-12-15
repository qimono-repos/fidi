# specs/: spec-driven development in FIDI

Qimono (TM) writes the spec before the code. A spec says **what** and **why**
and how we will **know it works**; code and tests follow from it. Specs live in
git next to the code, so a change of mind is a reviewed diff, not a lost chat.

## The loop

1. **Spec.** Write or update the spec file: problem, scope, contract,
   acceptance criteria. Status `draft`.
2. **Agree.** Albert reads it; open questions get answers or move to "Open
   questions". Status `accepted`.
3. **Tests first.** Each acceptance criterion becomes at least one test
   (unit, integration, CI job, or a manual check listed in the spec).
4. **Build.** Code until the tests pass. Status `in progress`.
5. **Done.** All criteria met, evidence linked (commit, CI run). Status `done`.

A spec may be `parked`: kept, not deleted, with the reason and the date.

## Rules

- **One spec, one file,** with a stable ID: `ZUMI-001`, `ZUMI-002`, ... IDs are
  never reused. The Linear issue carries the same ID in its title.
- **Acceptance criteria are testable.** "Works well" is not a criterion;
  "a classical-only server is refused and the app shows `transport refused`"
  is.
- **Policies win.** A spec never overrides FUNDAMENTO policies (P1 language,
  P3 fail fast, ...) or `AGENTS.md`. If a spec needs an exception, it says so
  under "Decisions needed" and the exception is decided first.
- **Specs describe behaviour, not tickets.** Priority, assignee and dates live
  in Linear (`project-management.md`), so re-prioritising never edits a spec.
- **No em dashes, write "Qimono (TM)",** dates in Paramaribo time (UTC-3).

## Spec template

```markdown
# ZUMI-0NN: Title

Status: draft | accepted | in progress | done | parked
Milestone: M0..M4
Depends on: ZUMI-0NN, ...

## Why
## Scope
## Out of scope
## Design / contract
## Acceptance criteria
- [ ] AC1 ...
## Decisions needed
## Open questions
```

## Index

- [zumi/](zumi/README.md): ZUMI, post-quantum alerts on your wrist.
- [project-management.md](project-management.md): Linear and Nextcloud, and
  how to say "go back" or "priority N" without Jira bureaucracy.
