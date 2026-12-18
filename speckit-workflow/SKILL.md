---
name: speckit-workflow
description: Use whenever running any speckit skill (speckit-specify, speckit-plan, speckit-tasks, speckit-implement, etc.) or creating a spec, feature branch, or specs/ directory. Dictates how branches and spec files are named, preferring the associated Linear ticket over speckit's numbered system.
---

# Working With Speckit

These rules govern how the `speckit-*` skills are used in this project. They
override speckit's defaults wherever they conflict.

## Naming comes from Linear first

The name of a feature's **git branch** and its **spec directory**
(`specs/<name>/`) MUST come from the associated Linear ticket. Speckit's
numbered system (`001-…`, `002-…`, or a timestamp) is only a **fallback**
for work that has no Linear ticket.

### Resolution order

1. **A Linear ticket exists** (the user named one, or the work clearly maps
   to one — look it up with the Linear tools, e.g. `get_issue` /
   `list_issues`). Use the ticket:
   - Branch name: the ticket's Linear-suggested branch name (`gitBranchName`
     from `get_issue`) when available; otherwise
     `<ticket-id-lowercase>-<short-kebab-title>` (e.g. `eng-123-user-onboarding`).
   - Spec directory: the **same string** as the branch name, so
     `specs/eng-123-user-onboarding/`.
2. **No Linear ticket can be found.** Ask the user whether there is one or
   whether to create one. Only if the user confirms there is none, fall
   back to speckit's own numbering (sequential by default, per
   `feature_numbering` in `.specify/init-options.json`).

Never invent a ticket ID. If the ticket is ambiguous, ask.

### How to apply it in speckit

Speckit already supports overriding both names; use these hooks rather than
renaming things afterwards:

- **Branch**: pass the chosen name as `GIT_BRANCH_NAME` when running
  `/speckit-specify`, so the branch script uses it verbatim and skips its
  own number/prefix generation.
- **Spec directory**: set `SPECIFY_FEATURE_DIRECTORY` to `specs/<name>`
  (same `<name>` as the branch), so `spec.md`, `plan.md`, `tasks.md` and
  `checklists/` land there.
- Do **not** pass `--number` or `--timestamp` to `create-new-feature.sh`
  when a ticket name is in use.

Downstream skills (`speckit-plan`, `speckit-tasks`, `speckit-implement`, …)
locate the feature through the recorded feature directory, so the Linear-based
name carries through with no further action.

### Fallback example

| Situation | Branch | Spec directory |
|-----------|--------|----------------|
| Ticket `ENG-123` "User onboarding" | `eng-123-user-onboarding` | `specs/eng-123-user-onboarding/` |
| No ticket (confirmed with user) | `004-user-onboarding` | `specs/004-user-onboarding/` |
