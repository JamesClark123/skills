---
name: speckit-workflow
description: Use whenever running any speckit skill (speckit-specify, speckit-plan, speckit-tasks, speckit-implement, etc.) or creating a spec, feature branch, or specs/ directory. Dictates how branches and spec files are named (Linear ticket before speckit numbering) and requires an approved Figma design before the specify step finishes.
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

## The spec ships with its design

A spec is the feature's PRD, and like any PRD it goes together with a
design whenever the feature needs one. The **last step of
`/speckit-specify`** is producing that design in Figma and getting it
approved. Specify is **not finished** until this is done: do not report
specify as complete, and do not move on to `speckit-clarify`,
`speckit-plan`, or any later step, while the design is pending.

### 1. Decide whether a design is needed

After `spec.md` is written and passes its quality checklist, decide:

- **Needed** — the feature adds or changes anything a user sees or
  interacts with (components, pages, flows, states, copy in the UI).
- **Not needed** — backend-only, infrastructure, or tooling work with no
  user-facing surface.

When unsure, ask the user. If no design is needed, record that in
`spec.md` (§4) with a one-line reason, and specify finishes as normal.

### 2. A finalized design was provided

If the user (or the Linear ticket) already provides a design that is
**finalized and approved**, do not redesign it:

- Record its Figma file and page links in `spec.md` (§4).
- Check it against the spec's user scenarios and requirements. If a
  scenario has no design, or the design shows something the spec does not
  cover, raise the gap with the user before continuing.
- With no gaps, specify finishes and the flow continues as usual.

A design the user has not explicitly called final is treated as a draft
and goes through §3.

### 3. Otherwise, generate the design and get it approved

1. **Design it**, following `design-workflow` (UI/UX Pro Max only if the
   project has no `DESIGN.md` yet; `/impeccable shape` to plan the UX flow
   from the spec's user scenarios) and `figma`.
2. **Put it on a WIP page** in the Figma file(s) that will own the
   feature, named per `figma` §5. With a Linear ticket that is
   `WIP - <TICKET-ID> <ticket title>`, matching the branch and spec
   directory. Lay it out per `figma` §3: one row per component or page
   (named for its intended `meta.title`) and one `Flow/<Name>` row per
   user scenario, using only published library components and tokens.
   Never touch a main page.
3. **Trace it to the spec.** Every user scenario and UI-facing
   requirement in `spec.md` maps to a row or flow, and every row or flow
   maps back to the spec. Annotate each row with the scenario or
   requirement IDs it covers (above or below the row, per `figma` §3).
4. **Present it for approval**: share the WIP page link, screenshots of
   each row, and the scenario → row mapping. Iterate on feedback, updating
   `spec.md` too whenever feedback changes requirements.
5. **Wait for explicit approval.** Only a clear statement from the user
   that the design is approved/final counts; silence, "looks good so far"
   or approval of part of the design does not. Until then, stay in
   specify.

### 4. Record it in `spec.md`

Add a `## Design` section to `spec.md`:

```markdown
## Design

- **Status**: Approved | Not required (<reason>)
- **Figma**: <file name> › <page name> — <link> (one line per file)
- **Approved**: <YYYY-MM-DD> by <who>
- **Coverage**:
  - US1 → `Flow/SignIn`, `Auth/SignInForm`
  - FR-004 → `Auth/SignInForm` (`InteractionInvalidCredentials`)
```

Record the WIP page in the owning package's `figma.manifest.json`
(`wipPages`, with the ticket) per `figma` §7.

### After specify

- The approved WIP page is the design `speckit-plan` and `speckit-tasks`
  build on, and `speckit-implement` implements it story-first per
  `storybook` and `figma` Workflow B. Tasks MUST include the `figma`
  cleanup task that, after merge, updates the main page and removes the
  WIP page.
- If a later step (`speckit-clarify`, planning, implementation) changes a
  requirement the design depends on, update the design and the spec
  together, and get the change approved again before continuing.
