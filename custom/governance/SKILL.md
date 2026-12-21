---
name: governance
description: Use when amending the project constitution or rules, bumping the constitution version, running a Constitution Check in a plan, or resolving conflicts between guidance and the rules.
---

# Governance

These rules supersede ad-hoc style preferences and individual contributor
habits. When code, review feedback, or tooling configuration conflicts with
any rule, the constitution wins until amended.

**Constitution location**: `.specify/memory/constitution.md`

**Amendment procedure**:

1. Open a PR that modifies `.specify/memory/constitution.md` and the
   affected skill(s) in the shared skills repo
   (`JamesClark123/skills`, mounted at `.claude/skills/shared/`), then
   update the submodule in each consuming repo.
2. Include a Sync Impact Report (as an HTML comment at the top of
   `.specify/memory/constitution.md`) describing the version bump, changed
   principles, and templates touched.
3. Bump `CONSTITUTION_VERSION` per semantic versioning:
   - **MAJOR**: Removing a principle, redefining a principle in a
     backwards-incompatible way, or changing governance procedure.
   - **MINOR**: Adding a new principle or materially expanding an existing
     one.
   - **PATCH**: Wording clarifications, typo fixes, non-semantic refinements.
4. Update `LAST_AMENDED_DATE` to the merge date (ISO `YYYY-MM-DD`).

**Compliance review**: Reviewers MUST confirm constitutional compliance
before approving a PR. Plans generated via `/speckit-plan` MUST gate on the
Constitution Check section against the shared skills in
`.claude/skills/shared/`; violations
MUST be recorded in the plan's Complexity Tracking table with explicit
justification, or the plan revised to comply.

**Runtime guidance**: Day-to-day implementation guidance lives in
`CLAUDE.md` and the active feature plan under `specs/`. Those documents MUST
NOT contradict these rules; if they appear to, the constitution governs and
the guidance file MUST be corrected.

**Version**: this skill is shared across repos, so it carries no version of its own. Each
repo's constitution (`.specify/memory/constitution.md`) records that repo's
`CONSTITUTION_VERSION`, ratification date, and last-amended date.
