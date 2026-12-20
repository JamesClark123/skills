---
name: design-workflow
description: Use whenever doing UI, UX, or visual design work (new projects, pages, components, redesigns, critiques, audits, polish) to decide whether to use the ui-ux-pro-max or impeccable skill, in which order, and how to hand off between them without conflicts.
---

# Design Workflow: UI/UX Pro Max + Impeccable

Two third-party design skills are available. They are complementary, not
interchangeable, and MUST NOT both drive the same task:

- **`ui-ux-pro-max`** — a searchable database of styles, palettes, font
  pairings, UX guidelines and stack rules. Its job here is **Phase 1 only**:
  choosing a baseline design system and writing `MASTER.md`.
- **`impeccable`** — a design director playbook with sub-commands
  (`/impeccable <command>`), a design detector and an optional edit hook.
  It owns **Phase 2 and Phase 3**: shaping, building, critiquing and
  polishing.

## Pick the phase first

| Situation | Phase | Use |
|-----------|-------|-----|
| New product/app with no `DESIGN.md`, or the user asks for a design system, palette, or font pairing | 1 | `ui-ux-pro-max` → then hand off (below) |
| Plan a flow, page, or feature before building | 2 | `/impeccable shape` |
| Build or change UI against an existing design direction | 2 | `impeccable` (new-work, or `layout`, `typeset`, `colorize`, `animate`, …) |
| Review a design or implementation | 3 | `/impeccable critique` |
| Pre-ship checks | 3 | `/impeccable audit`, then `polish`, then `harden` |
| Project already has a `DESIGN.md` | 2–3 | `impeccable` only; skip Phase 1 |
| Quick stack lookup (e.g. "Next.js suspense UX rule") | — | `ui-ux-pro-max` search only (`--domain` / `--stack`), no persisted output |

If the phase is unclear, ask. Do not run both skills "to be safe".

## Phase 1 — Discovery & system setup (UI/UX Pro Max)

1. Check for an existing `DESIGN.md` or `design-system/*/MASTER.md`. If one
   exists, read it and skip to the handoff (or to Phase 2 if `DESIGN.md`
   is already current). Never pass `--force` without the user's say-so.
2. Generate the system, persisted at the project root:
   `python scripts/search.py "<product> <industry> <keywords>" --design-system --persist -p "<Project>" --output-dir "<project-root>"`
   Add `--tokens dtcg` to also emit `tokens.json`, and
   `--variance/--motion/--density` to match the surface.
3. Show the user the chosen style, palette and font pairing and get
   agreement before moving on.

### Handoff: make Impeccable see the system (required)

Impeccable reads `PRODUCT.md` and `DESIGN.md`, not `MASTER.md`. Without
this step its detector and hook will flag UI/UX Pro Max's choices (fonts,
palettes) as generic patterns.

1. Run `/impeccable init` to capture `PRODUCT.md` (users, purpose,
   platform, surface mode).
2. Write a root `DESIGN.md` from `MASTER.md`, in Impeccable's DESIGN.md
   format (tokens in frontmatter; `## Colors`, `## Typography`,
   `## Layout`, … sections). If code already implements the system, run
   `/impeccable document` instead and check it against `MASTER.md`.
   Mark the fonts and palette as **pinned** so Impeccable honors them.
3. If the detector still flags a pinned choice (e.g. `overused-font`),
   allow it explicitly rather than changing the design:
   `npx impeccable ignores add-value overused-font "<Font>" --reason "Pinned in DESIGN.md"`.
4. From now on `DESIGN.md` is the **single source of truth**. `MASTER.md`
   is a historical record: do not edit it, and do not regenerate it to
   change the design. Page-level overrides go into `DESIGN.md`, not
   `design-system/*/pages/`.

## Phase 2 — Shaping & building (Impeccable)

- Start a new surface with `/impeccable shape` to plan the UX flow, then
  build against `DESIGN.md`.
- Use the targeted commands (`layout`, `typeset`, `colorize`, `animate`,
  `clarify`, `onboard`, `adapt`, …) for focused changes.
- If the design direction itself needs to change, update `DESIGN.md`
  (via `/impeccable document` or by hand) and tell the user; do not go back
  to UI/UX Pro Max for a new palette mid-build unless the user asks.

## Phase 3 — Critique & polish (Impeccable)

Before shipping a UI change, run in this order and fix findings between
steps:

1. `/impeccable critique` — UX review and heuristic score.
2. `/impeccable audit` — accessibility, performance, responsive.
3. `/impeccable polish` — final quality pass and generic-AI-layout cleanup.
4. `/impeccable harden` — errors, empty/loading states, i18n, edge cases.

## Avoiding conflicts

- **Invoke explicitly.** Prefer `/impeccable <command>` and name
  `ui-ux-pro-max` explicitly, so only one playbook is active at a time.
  `ui-ux-pro-max`'s description is narrowed to Phase 1 for this reason.
- **One aesthetic authority.** After the handoff, Impeccable + `DESIGN.md`
  decide. Treat UI/UX Pro Max search results as suggestions, never as
  overrides of `DESIGN.md`.
- **Keep context lean.** Install both skills at **project** scope, and
  only install `ui-ux-pro-max` in projects still in Phase 1 (or
  greenfield repos). Do not load the other skill's references unless the
  phase needs them.
- **Edit hook.** Impeccable's design hook comes from `npx impeccable install`
  (project scope), not from copying the skill. With it on, fix or
  explicitly waive its findings before calling UI work done.

## Project rules still apply

Both skills operate inside the project's own rules, which win on conflict:
components follow `react-mvc-fc` and `react-routing`; every visual
change is reflected in Storybook per `testing-discipline` and
`storybook`; Figma sync follows `figma` (proposals on `WIP - ` pages,
never the main page); tokens and code follow `naming-and-layout`
and `coding-conventions`.
