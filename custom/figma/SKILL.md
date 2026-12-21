---
name: figma
description: Use when interacting with Figma in any way: pushing code to Figma, pulling designs into code, creating or laying out Figma files and their main page, proposing design changes on a WIP page, cleaning up after a design change merges, or deciding which tools may touch Figma.
---

# Figma Design Sync

This rule governs every interaction with Figma in this monorepo: which
tools may touch it, how the Figma project is organized and laid out, how
proposed changes are kept apart from what has shipped, and the two
directions the sync runs in — **push** (code → Figma) and **pull**
(Figma → code). The Storybook side (story files, viewport stories, design
references, the story-first implementation loop) is owned by `storybook`;
`react-mvc-fc` / `react-routing` own the layering the Figma files mirror.

Figma is where appearance is *designed* and *reviewed*. Storybook remains
the only executable description of it (see `storybook`).

## 1. Tooling and entry points

- The **Figma MCP server** (the `figma` plugin) is the only sanctioned
  way to read from or write to Figma. Hand-rolled Figma REST clients,
  `figma-api` npm packages, and "paste this into the Figma console"
  instructions MUST NOT be introduced without a constitution amendment.
- Figma **skills are mandatory prerequisites**, not suggestions. Load the
  skill *before* the tool call and pass its name in the tool's
  `skillNames` parameter:

  | Task | Skill to load first |
  |------|---------------------|
  | Any `use_figma` call, without exception | `/figma-use` |
  | Creating/updating variables, styles, components, variant sets | `/figma-generate-library` (+ `/figma-use`) |
  | Building or updating a composed screen/page/modal or flow | `/figma-generate-design` (+ `/figma-use`) |
  | Writing `.figma.ts` Code Connect templates | `/figma-code-connect` |
  | Creating a new file | `/figma-create-new-file` |

- **Read before write, always.** `get_metadata`, `get_screenshot`,
  `get_design_context`, `get_variable_defs`, `get_libraries`, and
  `search_design_system` are cheap and non-destructive; use them to
  establish the current state before any mutating call. A push that
  begins with a write is a bug.
- **Authentication is the MCP server's job.** No package may introduce a
  `FIGMA_TOKEN`, `FIGMA_FILE_KEY`, or similar environment variable for
  agent-driven sync. If a future CI job genuinely needs a Figma
  credential, it follows Rule VIII (`env.ts` + `.env.example`) like any
  other secret — but the day-to-day workflow MUST NOT depend on one.
- `create_new_file` MUST NOT be called for a file that already has a
  `fileKey` recorded in a manifest (§7). Duplicated files are the single
  most expensive mistake in this workflow — every subscription, component
  key, and Code Connect mapping points at the old file.

## 2. Project and files

There is exactly **one** Figma project for this repository:

> **Project name: `example-project`**

All files live directly in that project (no category folders). There is
one file per visual concern, and nothing else:

| File | Name | Holds | Code source |
|------|------|-------|-------------|
| Styles | `styles` | Variables, text/effect styles, token documentation | `@tms/styles-tailwind` |
| Components | `components` | Every shared UI component | `@tms/components-react` |
| One per feature | `feature-<name>` (e.g. `feature-auth`) | That feature's components, their states, and its flows | A feature package, `src/packages/features/<name>/` (`@tms/feature-<name>`) |
| One per app | `app-<name>` (e.g. `app-web`) | The app's pages and its user flows | A package under `src/apps/` |

```
example-project (project)
├── styles
├── components
├── feature-auth
├── feature-forms
└── app-web
```

**Rules**:

- A second project, or a per-branch / per-ticket file, MUST NOT be
  created. Proposed changes go on a WIP page inside the owning file (§5).
- `libs`, `repositories`, `services`, and `infra` have no visual output
  and get no file. A feature or app gets its file the first time it ships
  a story, in the same PR.
- **Files export, consumers instance.** Each file publishes what its
  consumers use, and the composition direction mirrors `react-mvc-fc`
  exactly (§4):

  ```
  styles → components → feature-* → app-*
  ```

## 3. The main page and its layout

Every file has **one main page**, named `Main`, that holds everything the
file contains. The main page is always a reflection of **what is on the
`main` branch in code** — nothing else, nothing unmerged.

**Rows.** The main page is a vertical stack of rows. Each row is one
concern, wrapped in a Figma **Section** named for it:

- A **component / page row** mirrors one story file (see `storybook`): the
  section is named exactly the story's `meta.title` (`Components/Button`,
  `Auth/SignInForm`, `Pages/SignInPage`), and it contains one frame per
  story export, named exactly the export identifier.
- A **flow row** shows a user journey (sign-in, onboarding, checkout): the
  section is named `Flow/<Name>` and contains one frame per step, built
  from instances of the page/feature frames (never redrawn), with the
  transition labelled between steps.

**Left to right inside a row.** A row reads left-to-right: a component
followed by each of its states (in story export order, which is
narrow-to-wide and light-before-dark for viewport frames), or a flow's
steps in the order a user meets them. A row never wraps onto a second
line.

**Top to bottom between rows.** Each subsequent component or flow goes
**lower** on the page. Order rows by `meta.title` for component/page
rows, followed by flow rows; a new row is inserted in that order, moving
the rows below it down, never placed beside an existing row.

**Annotations and comments.** Titles, descriptions, notes, redlines, and
Figma comments go **above or below** the row or frame they describe,
never beside it in the row and never on top of it:

- Reserve an annotation band above each row (title, short description,
  source path) and below it (notes); leave clear space between one row's
  lower band and the next row's upper band.
- **Annotations and comment pins MUST NOT overlap any component, frame,
  or other design.** If a note does not fit its band, enlarge the band and
  move the rows below down. Check with `get_screenshot` after placing
  annotations.
- The file's header (package, repo path, `main` commit of the last sync)
  sits at the top of the main page, above the first row.

**Frames.**

- Every frame MUST use auto-layout. Absolute `x`/`y` positioning is for
  placing frames and sections on the canvas, never for arranging content
  inside one.
- A `Visual<Category><Theme>` frame MUST be **exactly the width of that
  category's representative viewport** in `@tms/storybook/viewports` —
  390px for `mobile`, 768px for `tablet`, 1440px for `desktop`. Height is
  auto (hug contents) unless the story genuinely depends on a fixed
  height. A frame whose width is eyeballed is worse than no frame.
- Frames carry the viewport name in their `description` (e.g. "Mobile
  (390×844) · light"), because the frame NAME is fixed to the story
  export. An interaction frame's `description` names the interaction that
  produces the depicted state.
- A file MUST NOT get frames for a viewport category its package does not
  target (see `storybook` §2).

## 4. Styles, components, and reuse

**The `styles` file** is the design system's foundation.

- It is the **only** place where variable collections, variables, text
  styles, and effect styles may be defined. It MUST be published as a
  team library; every other file subscribes to it.
- Its main page has one row per token concern, top to bottom: `Color`,
  `Typography`, `Spacing`, `Radius`, `Elevation`, `Viewports`. Each row
  renders its tokens left-to-right as swatches/specimens bound to the real
  variables — never as hardcoded rectangles. The `Viewports` row shows
  every viewport in `@tms/storybook/viewports`, grouped by category, as
  proportionally-scaled specimens labelled with their true dimensions and
  Tailwind breakpoint band.
- **Code is the source of truth for tokens.**
  `src/packages/styles/tailwind/src/globals.css` is authoritative:
  - The `Theme` collection has modes `Light` (from `:root`) and `Dark`
    (from `.dark`).
  - A CSS custom property maps to a variable named for it without the
    leading `--`, namespaced by kind: `--primary-foreground` →
    `color/primary-foreground`, `--radius` → `radius/base`.
  - Semantic variables alias primitives; they MUST NOT duplicate raw
    values.
  - Every variable MUST have explicit `scopes` (never `ALL_SCOPES`) and
    explicit `codeSyntax` for WEB set to `var(--<token>)`.
- **No hardcoded values anywhere in the project.** Every fill, stroke,
  radius, gap, and text style in any file MUST be bound to a variable or a
  shared style. A token a design needs is added to `globals.css` **first**,
  pushed to `styles`, and only then used.

**Publish once, instance everywhere.** Nothing in this project is drawn
twice.

- The `components` file is the **component library** and MUST be
  published. Each component row contains the real `COMPONENT` /
  `COMPONENT_SET` node first, then its states; variant properties mirror
  the code component's props (for `cva`-based components, the `variants`
  keys), using the same names and values.
- Each `feature-*` file composes **instances** of `components` and
  publishes its top-level feature frames as components. Each `app-*` file
  composes **instances** of those feature components.
- Consumer files MUST NOT define local components, local color/text
  styles, or local variables. Discovery goes through `get_libraries` then
  `search_design_system`, and instances are created via
  `importComponentByKeyAsync` — never by copying, redrawing, or
  reconstructing a component from primitives.
- **Instances MUST NOT be detached.** If a design needs something an
  instance cannot express, the fix is a new variant (or component) in the
  file that owns it, pushed from code. A detach is a design-system bug; if
  one is unavoidable, call it out in the PR description with the reason
  and a follow-up.
- The dependency direction MUST NOT be inverted: `components` never
  instances a feature, and a feature never instances an app page.

## 5. Proposed changes live on WIP pages

Suggested or in-progress design changes are **never** made on the main
page.

- Create a **new page** in the file that owns the change, named:
  1. `WIP - <TICKET-ID> <ticket title>` when there is an associated Linear
     ticket (e.g. `WIP - ENG-123 Sign-in redesign`); otherwise
  2. `WIP - <project name>` when the work belongs to a named project;
     otherwise
  3. `WIP - <short general description>` (e.g. `WIP - Denser data tables`).

  Look up the ticket before falling back. Every unmerged change page MUST
  start with `WIP - `.
- A WIP page follows the same layout rules as the main page (§3). Lay out
  only the rows that change; where it helps review, show the current
  version (an instance from the main page) to the left of the proposed
  one, and annotate the difference above or below.
- A change that spans files gets a WIP page, with the same name, in each
  file it touches.
- Record each WIP page in the manifest (§7) and link it from the
  ticket/PR.

**Cleanup after merge.** The main page only changes once the code is on
`main`:

1. When the implementing PR is opened, create a cleanup task for it — a
   Linear sub-issue of the ticket when there is one, otherwise a checklist
   item in the PR description — titled `Figma cleanup: <WIP page name>`.
2. After the PR merges, run the cleanup: push the merged code to the
   **main page** (Workflow A, from `main`), verify with `get_screenshot`
   that the main page now matches, then delete the WIP page and its
   manifest entry, and close the task.
3. A WIP page whose change is abandoned is deleted (with confirmation)
   rather than left behind.

## 6. Code Connect

- Every published Figma component SHOULD have a Code Connect mapping to
  its code component, so a pulled design names the real import instead of
  a guess.
- Templates are **parserless `.figma.ts` files** colocated with the
  component source, mirroring its filename and casing
  (`src/packages/components/react/src/ui/button.tsx` → `…/ui/button.figma.ts`).
  `.figma.tsx` / `figma.connect()` (parser-based) MUST NOT be used.
- `.figma.ts` files are configuration, not shipped source: they MUST be
  listed in the owning package's `coverage.exclude` and MUST NOT be
  imported by runtime code.
- Code Connect requires published components and an Organization or
  Enterprise plan. Where that is unavailable, the package README MUST say
  so, and the manifest (§7) is the fallback mapping.

## 7. The sync manifest

Every package that participates in the sync MUST commit a
`figma.manifest.json` at its package root. The filename is fixed by this
rule (it is a tool/config artifact, exempt from Rule IV's camelCase
default, like `docker-compose.yml`). Each package maps to exactly one
Figma file (§2).

```jsonc
{
  "project": "example-project",
  "lastSyncedCommit": "e973c37", // a commit on main
  "files": {
    "feature-auth": {
      "fileKey": "3qULp35AgNVkQeibDjVsHX",
      "publishedLibrary": true,
      "mainPage": "0:1",
      "rows": {
        "Auth/SignInForm": {
          "nodeId": "12:34",
          "storyFile": "src/web/__stories/sign-in-form.stories.tsx",
          "frames": {
            "Default": "12:35",
            "VisualMobileLight": "12:41",
            "Interaction": "12:53"
          }
        }
      },
      "flows": {
        "Flow/SignIn": { "nodeId": "14:2" }
      },
      "wipPages": {
        "WIP - ENG-123 Sign-in redesign": { "nodeId": "20:1", "ticket": "ENG-123" }
      }
    }
  }
}
```

- The manifest is the authoritative code-side record of *what exists in
  Figma*. Every push and every pull MUST update it in the **same commit**
  as the code it syncs.
- Node IDs — not names — are what a sync targets. Names are the
  human-readable index and the fallback when an ID is missing; IDs are
  what make an update an update instead of a duplicate.
- Renaming is a two-sided operation: renaming a story export or a
  `meta.title` MUST rename the corresponding frame/row in the same sync,
  or the mapping silently forks.
- Packages that own a manifest MUST expose a `figma:check` script that
  verifies, offline: every story file has a row entry, every row entry
  points at an existing story file, and every exported story has a frame
  entry (and vice versa). Packages with no Figma surface MAY expose a
  no-op so `pnpm -r run figma:check` succeeds workspace-wide.
- `figma:check` MUST pass before a design-sync PR merges. It is
  deliberately **not** part of the Rule V merge gate: design drift must
  never block an unrelated code change.

## 8. Workflow A — push (code → Figma)

Used to seed files and to keep the main page honest about what ships.
**Only code on `main` is pushed to a main page.** Pushing from a feature
branch targets that branch's WIP page instead.

1. **Read the manifest.** If the file has no `fileKey`, create it
   (`/figma-create-new-file`) in the `example-project` project with the name from §2,
   create its `Main` page, and record the keys immediately.
2. **Foundations first.** Confirm via `get_libraries` that the target
   file subscribes to the published `styles` library. Push in dependency
   order: `styles`, then `components`, then features, then apps — each
   layer binds to the one below.
3. **Capture what the story really renders.** For a running Storybook,
   `generate_figma_design` against the story's iframe URL gives a
   pixel-accurate reference — including images, which `use_figma` cannot
   fetch. Use it as a reference only: rebuild the frame from real
   component instances and delete the capture before finishing.
4. **Upsert, never append.** For each story file, upsert its row by
   manifest node ID (falling back to exact name), keeping the layout of
   §3; for each export, upsert its frame the same way. A row or frame that
   already exists is updated in place.
5. **Bind everything** to library variables, styles, and component
   instances (§4). A pushed frame containing a raw hex or a redrawn button
   is not done.
6. **Work incrementally.** One `use_figma` call per row or small group of
   rows; every mutating script returns the node IDs it created or changed;
   validate layout and annotation spacing with `get_screenshot` before
   moving on.
7. **Write the IDs back** to the manifest, update `lastSyncedCommit` and
   the main page header, and commit.

**Never push** production data, real user records, or credentials into
Figma.

## 9. Workflow B — pull (Figma → code), the design-first loop

Used when a new component, page, or flow — or a change to an existing one
— is designed in Figma before it exists in code.

1. **Design on a WIP page** (§5) in the owning file, using only published
   library components and variables (§4). Name new rows with the intended
   `meta.title` and new frames with the intended export names.
2. **Pull the design.** `get_metadata` for the WIP page's rows and frames,
   `get_design_context` per frame for structure and token usage,
   `get_variable_defs` for the tokens involved, `get_screenshot` per
   frame.
3. **Reconcile tokens before code.** Every variable the design uses MUST
   already exist in `globals.css`. If one does not, add it to
   `@tms/styles-tailwind` and push it to `styles` *first* — code remains
   the source of truth for tokens even when the design surfaced the need.
4. **Implement story-first** following `storybook` §5: commit the
   screenshots as design references, write red stories, delete stale
   baselines, implement, regenerate baselines and compare.
5. **Update the manifest**, create the cleanup task (§5), and commit. Do
   **not** touch the main page in this PR — it changes only after merge,
   via the cleanup. If the implementation intentionally deviates from the
   design, say so in the PR; the cleanup push records what actually
   shipped.

## 10. Direction of truth

When code and Figma disagree, this table decides — not whoever synced
last:

| Concern | Source of truth | Sync direction |
|---------|-----------------|----------------|
| Design tokens, color/type/spacing scales, themes | Code (`@tms/styles-tailwind`) | code → Figma |
| The viewport catalogue, and which sizes a package supports | Code (`@tms/storybook/viewports`) | code → Figma |
| Everything on a main page | Code on `main` | code → Figma |
| A *proposed change* to an implemented component, page or flow | Figma (WIP page) | Figma → code |
| A new component, screen, page, or flow | Figma (WIP page) | Figma → code |
| Behavior, state, data shape, routing, a11y semantics | Code | never sourced from Figma |

- A main page that disagrees with `main` is stale: fix it with Workflow A,
  never by pulling from it.
- The sync direction for a given operation MUST be stated up front. "Sync
  Figma" is not an instruction; "push `components` to its main page" and
  "pull `WIP - ENG-123 Sign-in redesign` from `feature-auth`" are.

## 11. Safety when writing to Figma

Figma writes are outward-facing and visible to everyone with file
access; several are effectively irreversible.

- **Confirm before destroying.** Deleting or renaming a page, row,
  component, variable, or style that this run did not create requires
  explicit user confirmation; running a cleanup task the user asked for
  counts as confirmation for that task's WIP page. Detaching instances,
  unpublishing a library, and publishing a library update all require
  confirmation too — a publish propagates to every subscriber.
- **Failed `use_figma` scripts are atomic — do not blind-retry.** Read
  the error, fix the script, then re-run.
- Keep scripts small, validate after each step, and return every affected
  node ID. A single mega-script that builds a whole file is not
  acceptable, however tempting.
- Never edit the main page to try out an idea; exploratory work goes on a
  `WIP - ` page and is cleaned up in the same session if it is not kept.

## 12. Adoption status

The layout above replaces the earlier folder-per-category,
page-per-story-file layout. Migration, to be done in the PRs that first
touch each file:

- Packages have moved under `src/packages/` and `@tms/features` has been
  split into one package per feature (`repository-structure`); manifests
  move with their packages.
- Existing files (`styles-tailwind`, `components-react`, `features`,
  `web`) sit in folders and use one page per story file. Each is moved to
  the project root, renamed per §2 (`styles`, `components`, `app-web`),
  and its pages consolidated into rows on a single `Main` page. The
  `features` file is split into `feature-auth` and `feature-forms`.
- Existing manifests use the old `folder` / `pages` shape; each is
  rewritten to the `files` / `rows` shape of §7 in the same PR, and
  `scripts/figmaCheck.mjs` is updated to read it.
- Every package without a manifest gets one from the first sync that
  touches it, and a no-op `figma:check` is added to the rest at the same
  time.
- No Code Connect templates exist; §6 applies from the first published
  component library onward, plan permitting.

## Rationale

A design tool and a component library drift apart by default: the same
button ends up drawn four times in Figma, none of them matching the `cva`
variants that actually ship. Pinning a mechanical mapping — file → row →
frame against package/feature → story file → story export — makes both
directions of sync derivable rather than remembered. One main page per
file, read left-to-right within a concern and top-to-bottom across
concerns, means anyone can open a file and see everything it contains in
a predictable place. Keeping the main page a strict reflection of `main`,
with every proposal on a named `WIP - ` page and an explicit cleanup after
merge, means the design file never claims something has shipped that has
not, and proposals never quietly overwrite what has.
