---
name: figma-storybook
description: Use when interacting with Figma in any way: pushing components to Figma, pulling designs from Figma into code, mirroring the repo structure in Figma, or deciding which tools may touch Figma alongside Storybook.
---

# Figma ↔ Storybook Design Sync

This rule governs every interaction with Figma in this monorepo: which
tools may touch it, how the Figma project mirrors the repository, and the
two directions the sync runs in — **push** (code → Figma) and **pull**
(Figma → code). It sits alongside `testing-discipline.md` (which owns the
Storybook test modes) and `react-mvc-fc.md` / `react-routing.md` (which own
the layering the Figma structure mirrors).

Storybook remains the **only** executable description of a component's
appearance and behavior. Figma is where that appearance is *designed* and
*reviewed*; it never becomes a test runner, and it never replaces a
Storybook mode.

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
  | Building or updating a composed screen/page/modal | `/figma-generate-design` (+ `/figma-use`) |
  | Writing `.figma.ts` Code Connect templates | `/figma-code-connect` |
  | Creating the project's first file | `/figma-create-new-file` |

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
- `create_new_file` MUST NOT be called for a package that already has a
  `fileKey` recorded in its manifest (§6). Duplicated files are the
  single most expensive mistake in this workflow — every subscription,
  component key, and Code Connect mapping points at the old file.

## 2. The Figma project mirrors the monorepo

There is exactly **one** Figma project for this repository:

> **Project name: `TMS`**

The mapping between repository and Figma is fixed and mechanical, so
either side can be derived from the other:

| Monorepo                                   | Figma                                    |
|--------------------------------------------|------------------------------------------|
| The repository                             | One project — `TMS`                      |
| A category under `src/` (`components/`, …) | One folder, named exactly for the category |
| A workspace package                        | One file, named for the package minus its `@tms/` scope |
| A story file (`__stories/X.stories.tsx`)   | One **page**, named exactly `meta.title`  |
| A story export (`export const Default`)    | One **frame**, named exactly the export identifier |

Concretely:

```
TMS (project)
├── styles/
│   └── styles-tailwind          ← the Foundations library (§3)
├── components/
│   └── components-react         ← the component library (§4)
├── features/
│   └── features
└── apps/
    └── web
```

**Rules**:

- A second project, or a per-feature / per-branch file, MUST NOT be
  created. Exploratory work happens on a scratch page inside the owning
  file (prefixed `WIP · `) or in a Figma branch, never in a new file.
- Folders exist **only** for categories that own a visual surface —
  `apps`, `components`, `features`, `styles`. `libs`, `repositories`,
  `services`, and `infra` have no visual output and MUST NOT be given
  folders. A category gets its folder the first time one of its packages
  ships a story or a token, in the same PR.
- File names drop the scope and keep the package's kebab-case name:
  `@tms/components-react` → `components-react`, `@tms/styles-tailwind` →
  `styles-tailwind`, `@tms/web` → `web`, `@tms/features` → `features`.
- **One page, one concern.** A page holds exactly one story file's
  worth of design — one component, one view, one feature, one screen.
  Two components MUST NOT share a page, and one component MUST NOT be
  split across pages. The page name is the story's `meta.title` verbatim
  (`Components/Button`, `Auth/SignInForm`), which makes page ↔ story file
  resolvable in both directions without a lookup.
- **One frame, one story.** Every exported story becomes exactly one
  top-level frame on that page, named exactly as the export identifier
  (`Default`, `VisualMobileLight`, `VisualDesktopDark`, `Interaction`,
  `InteractionInvalidCredentials`). Frames are laid out left-to-right in
  export order. For an interaction story, the frame depicts the state the
  `play` function asserts, and the frame's `description` names the
  interaction that produces it.
- Because the mapping is 1:1, a design variant that has no story has
  nowhere to live. Responsive or themed variations MUST be expressed as
  additional **story exports** (`VisualMobileLight`, `VisualTabletDark`)
  rather than as extra frames, suffixed frame names, or Figma-only
  variants.
- Every file SHOULD carry a `Cover` page as its first page, naming the
  package, its repo path, and the date of the last sync.
- Every frame MUST use auto-layout. Absolute `x`/`y` positioning is for
  placing frames on the canvas, never for arranging content inside one.

**Viewport frames.** The visual-regression stories that
`testing-discipline.md` requires per viewport category are what put the
supported sizes on the canvas, and their frames are how a designer sees
the design at each width:

- A `Visual<Category><Theme>` story's frame MUST be **exactly the width
  of that category's representative viewport** in
  `@tms/storybook/viewports` — 390px for `mobile`, 768px for `tablet`,
  1440px for `desktop`. A frame whose width is eyeballed is worse than no
  frame: it invites a designer to measure a breakpoint that does not
  exist. Height is auto (hug contents) unless the story genuinely depends
  on a fixed height.
- The frames for one page MUST be laid out **narrow-to-wide, light before
  dark within each category**, matching the story export order — so
  reading a page left-to-right reads the design responsively.
- Frames MUST carry the viewport name in their `description` (e.g.
  "Mobile (390×844) · light"), because the frame NAME is fixed to the
  story export and cannot also carry the dimensions.
- A package MUST NOT be given frames for a viewport category it does not
  target: `@tms/web` takes `WEB_VIEWPORTS`, so its pages have tablet and
  desktop frames and no mobile frame. Adding a mobile frame in Figma to a
  browser-only package is a design-system bug, not a design — the package
  widens its viewport set in code first, which produces the story, which
  produces the frame.

**Apps without stories**: an app's screens are still designed against
this mapping — a page per app page directory (`src/pages/<page>/`), named
`Pages/<PageName>`. An app page pulled from Figma MUST land in code with
a colocated story (`src/pages/<page>/__stories/<page>-page.stories.tsx`),
which then becomes the authoritative mapping for that Figma page. Pages
are routing-agnostic per `react-routing.md`, so they are directly
story-able; there is no exemption here.

## 3. Styles get their own file, and their own pages

`@tms/styles-tailwind` is the design system's foundation on both sides.

- The `styles-tailwind` Figma file is the **only** place where variable
  collections, variables, text styles, and effect styles may be defined.
  It MUST be published as a team library; every other file in the project
  subscribes to it.
- Its token documentation is split one-concern-per-page:
  `Foundations/Color`, `Foundations/Typography`, `Foundations/Spacing`,
  `Foundations/Radius`, `Foundations/Elevation`, `Foundations/Viewports`.
  Each page renders the tokens it documents as swatches/specimens bound
  to the real variables — never as hardcoded rectangles.
- **`Foundations/Viewports`** documents the shared viewport catalogue —
  every viewport in `@tms/storybook/viewports`, grouped by category, each
  a proportionally-scaled specimen labelled with its true dimensions and
  the Tailwind breakpoint band it falls in. It is a catalogue page, laid
  out like `Foundations/Color` and `Foundations/Radius`; the place a
  viewport appears at TRUE size is the `Visual<Category><Theme>` frames
  of §2, where designs are actually reviewed against a width. Code
  remains the source of truth: a viewport is added to the catalogue in
  `@tms/storybook/viewports` and pushed here, never invented on this
  page.
- **Code is the source of truth for tokens.**
  `src/styles/tailwind/src/globals.css` is authoritative:
  - The `Theme` collection has modes `Light` (from `:root`) and `Dark`
    (from `.dark`).
  - A CSS custom property maps to a variable named for it without the
    leading `--`, namespaced by kind: `--primary-foreground` →
    `color/primary-foreground`, `--radius` → `radius/base`.
  - Semantic variables alias primitives; they MUST NOT duplicate raw
    values.
  - Every variable MUST have explicit `scopes` (never `ALL_SCOPES`) and
    explicit `codeSyntax` for WEB set to `var(--<token>)`, so a designer
    reading the variable sees the exact string a developer writes.
- **No hardcoded values anywhere in the project.** Every fill, stroke,
  radius, gap, and text style on any page in any file MUST be bound to a
  variable or a shared style. If a design needs a value that no token
  provides, the token is added to `globals.css` **first**, pushed to the
  Foundations file, and only then used — a new token never originates as
  a loose hex in a component design.

## 4. Templates and reuse: publish once, instance everywhere

Nothing in this project is drawn twice.

- The `components-react` file is the **component library** and MUST be
  published. Each of its pages contains the real `COMPONENT` /
  `COMPONENT_SET` nodes for that component; variant properties mirror the
  code component's props (for `cva`-based components, the `variants`
  keys), using the same names and values.
- The `features` file composes **instances** of those published
  components. The `web` file composes **instances** of the feature
  frames — so feature pages MUST themselves publish their top-level
  `Feature` frames as components. The Figma composition direction mirrors
  `react-mvc-fc.md` exactly:

  ```
  styles-tailwind → components-react → features → apps
  ```

- Consumer files MUST NOT define local components, local color/text
  styles, or local variables. Discovery goes through `get_libraries` then
  `search_design_system`, and instances are created via
  `importComponentByKeyAsync` — never by copying, redrawing, or
  reconstructing a component from primitives.
- **Instances MUST NOT be detached.** If a design needs something an
  instance cannot express, the correct fix is a new variant (or a new
  component) in `components-react`, pushed from code. A detach is a
  design-system bug; if one is unavoidable, it MUST be called out in the
  PR description with the reason and a follow-up.
- The dependency direction MUST NOT be inverted: a component page never
  instances a feature or a screen.

## 5. Code Connect

- Every published Figma component SHOULD have a Code Connect mapping to
  its code component, so a pulled design names the real import instead of
  a guess.
- Templates are **parserless `.figma.ts` files** colocated with the
  component source, mirroring its filename and casing
  (`src/components/ui/button.tsx` → `src/components/ui/button.figma.ts`).
  `.figma.tsx` / `figma.connect()` (parser-based) MUST NOT be used.
- `.figma.ts` files are configuration, not shipped source: they MUST be
  listed in the owning package's `coverage.exclude` and MUST NOT be
  imported by runtime code.
- Code Connect requires published components and an Organization or
  Enterprise plan. Where that is unavailable, the package README MUST say
  so, and the manifest (§6) is the fallback mapping.

## 6. The sync manifest

Every package that participates in the sync MUST commit a
`figma.manifest.json` at its package root. The filename is fixed by this
rule (it is a tool/config artifact, exempt from Rule IV's camelCase
default, like `docker-compose.yml`).

```jsonc
{
  "project": "TMS",
  "folder": "components",
  "fileKey": "QiEF6w564ggoW8ftcLvdcu",
  "publishedLibrary": true,
  "lastSyncedCommit": "e973c37",
  "pages": {
    "Components/Button": {
      "nodeId": "12:34",
      "storyFile": "src/components/ui/__stories/button.stories.tsx",
      "frames": {
        "Default": "12:35",
        "VisualLight": "12:41",
        "VisualDark": "12:47",
        "Interaction": "12:53"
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
  `meta.title` MUST rename the corresponding Figma frame/page in the same
  sync, or the mapping silently forks.
- Packages that own a manifest MUST expose a `figma:check` script that
  verifies, offline: every story file has a page entry, every page entry
  points at an existing story file, and every exported story has a frame
  entry (and vice versa). Packages with no Figma surface MAY expose a
  no-op so `pnpm -r run figma:check` succeeds workspace-wide.
- `figma:check` MUST pass before a design-sync PR merges. It is
  deliberately **not** part of the Rule V merge gate: design drift must
  never block an unrelated code change.

## 7. Workflow A — push (code → Figma)

Used to seed the project and to keep Figma honest about what actually
ships.

1. **Read the manifest.** If the package has no `fileKey`, create the
   file (`/figma-create-new-file`) in the correct folder with the name
   from §2, and record the key immediately.
2. **Foundations first.** Confirm via `get_libraries` that the target
   file subscribes to the published `styles-tailwind` library. Tokens are
   pushed before components, components before features, features before
   apps — never out of order, because each layer binds to the one below.
3. **Capture what the story really renders.** For a running Storybook,
   `generate_figma_design` against the story's iframe URL
   (`http://localhost:6006/iframe.html?id=<story-id>`) gives a
   pixel-accurate reference — including images, which `use_figma` cannot
   fetch. Use it as a reference only: rebuild the frame from real
   component instances and delete the capture before finishing.
4. **Upsert, never append.** For each story file, upsert the page by
   manifest node ID (falling back to exact name); for each export, upsert
   the frame the same way. A frame that already exists is updated in
   place.
5. **Bind everything** to library variables, styles, and component
   instances (§3, §4). A pushed frame containing a raw hex or a redrawn
   button is not done.
6. **Work incrementally and in parallel.** One `use_figma` call per page,
   at most one `setCurrentPageAsync` per call, multi-page work fanned out
   as parallel calls in a single message. Every mutating script returns
   the node IDs it created or changed; validate with `get_screenshot`
   before moving on.
7. **Write the IDs back** to the manifest and commit.

**Never push** production data, real user records, or credentials into
Figma. Stories run on fixtures and MSW handlers; substituting real data
"for realism" publishes it to everyone with file access.

## 8. Workflow B — pull (Figma → code), the design-first loop

This is the loop used when a new component, page, or flow is designed in
Figma before it exists in code. The goal state is explicit: **the design
is the spec, and the Storybook suite goes green when the code matches
it.**

1. **Design in Figma** on the page whose name is the intended
   `meta.title`, using only published library components and variables
   (§3, §4).
2. **Pull the design.** `get_metadata` for the page's frame list,
   `get_design_context` per frame for structure and token usage,
   `get_variable_defs` for the tokens involved, `get_screenshot` per
   frame.
3. **Commit the design references.** Each frame's screenshot is written
   to `__stories/__figma__/<file>.stories.tsx/<Export>.png`, mirroring the
   `__screenshots__/` layout. These are *design references* for review.
   > **A Figma export MUST NOT be committed as a visual-regression
   > baseline** under `__stories/__screenshots__/`. Baselines are
   > byte-comparable renders produced by the real browser; a Figma export
   > differs in font rasterization, anti-aliasing, and subpixel layout far
   > beyond `expectVisualMatch`'s 1% tolerance. Seeding a baseline from
   > Figma either fails permanently or forces the tolerance so wide the
   > gate stops detecting regressions.
4. **Reconcile tokens before code.** Every variable the design uses MUST
   already exist in `globals.css`. If one does not, add it to
   `@tms/styles-tailwind` and push it back to the Foundations file
   (Workflow A) *first* — code remains the source of truth for tokens
   even when the design surfaced the need.
5. **Write the stories first.** Create or rename story exports so they
   match the frames 1:1, and write the assertions the design implies:
   structure and roles, accessibility expectations, and the interaction
   end states the frames depict. At this point the suite MUST be **red** —
   a green suite here means the stories assert nothing new.
6. **Delete stale baselines** for every changed story
   (`__stories/__screenshots__/<file>.stories.tsx/<name>-*.png`) so old
   pixels cannot pass for new design.
7. **Implement** the component/page until `pnpm test:unit` is green on
   everything except the visual mode.
8. **Regenerate baselines** (`pnpm test:unit -- --update`) and review the
   regenerated PNG against the committed `__figma__` reference. The PR
   MUST show both; a reviewer confirms they depict the same design. This
   comparison is a human/agent judgement, deliberately not an automated
   pixel gate.
9. **Update the manifest** and commit. Do **not** push back to Figma in
   the same PR — a pull followed by an immediate push ping-pongs the
   file. If the implementation intentionally deviates from the design,
   say so in the PR and run Workflow A for that page afterwards.

## 9. Direction of truth

When code and Figma disagree, this table decides — not whoever synced
last:

| Concern | Source of truth | Sync direction |
|---------|-----------------|----------------|
| Design tokens, color/type/spacing scales, themes | Code (`@tms/styles-tailwind`) | code → Figma |
| The viewport catalogue, and which sizes a package supports | Code (`@tms/storybook/viewports`) | code → Figma |
| An implemented component's structure, props, variant names | Code | code → Figma |
| A *proposed change* to an implemented component's visuals | Figma | Figma → code |
| A new component, screen, page, or flow | Figma | Figma → code |
| Behavior, state, data shape, routing, a11y semantics | Code | never sourced from Figma |

- Both sides changed since `lastSyncedCommit`? Reconcile explicitly,
  frame by frame — never blind-overwrite in either direction — and record
  the resolution in the PR description.
- The sync direction for a given operation MUST be stated up front. "Sync
  Figma" is not an instruction; "push `components-react` to Figma" and
  "pull `Auth/SignInForm` from Figma" are.

## 10. Safety when writing to Figma

Figma writes are outward-facing and visible to everyone with file
access; several are effectively irreversible.

- **Confirm before destroying.** Deleting or renaming a page, component,
  variable, or style that this run did not create requires explicit user
  confirmation. Detaching instances, unpublishing a library, and
  publishing a library update all require confirmation too — a publish
  propagates to every subscriber.
- **Failed `use_figma` scripts are atomic — do not blind-retry.** Read
  the error, fix the script, then re-run.
- Keep scripts small, validate after each step, and return every affected
  node ID. A single mega-script that builds a whole file is not
  acceptable, however tempting.
- Leave exploratory output behind a `WIP · ` page prefix and clean it up
  in the same session.
- Storybook's test modes are never relaxed to accommodate a design.
  "Figma looks right" is not a reason to skip a snapshot, drop an a11y
  assertion, or widen a visual tolerance; if the design cannot pass the
  a11y mode, the **design** changes.

## 11. Adoption status

The workflow above is normative for all new design work. Current gaps,
to be closed in the PRs that first exercise each step:

- `@tms/styles-tailwind` and `@tms/components-react` have files and
  manifests; both currently sit in a folder named `Test` rather than the
  `styles`/`components` folders §2 mandates. Moving them is the next
  push's job.
- `@tms/features` and `@tms/web` have Storybooks and viewport-covered
  visual stories, but no Figma file yet — so their pages and viewport
  frames do not exist on the Figma side. Creating those two files is the
  remaining work to make §2's mapping complete across the project.
- Only `@tms/styles-tailwind` and `@tms/components-react` ship
  `figma.manifest.json` and a `figma:check` script; each remaining
  package gets one from the first sync that touches it, and a no-op
  `figma:check` is added to the rest at the same time.
- `@tms/web` now has a Storybook (port 6009) with a story per page under
  `src/pages/<page>/__stories/`, so §2's app-page mapping can close its
  loop; the Figma file it maps to is the gap above, not the Storybook.
- No Code Connect templates exist; §5 applies from the first published
  component library onward, plan permitting.

## Rationale

A design tool and a component library drift apart by default: the same
button ends up drawn four times in Figma, none of them matching the
`cva` variants that actually ship. Pinning a mechanical mapping —
project → folder → file → page → frame against repo → category →
package → story file → story export — removes the judgement calls that
cause that drift and makes both directions of sync derivable rather than
remembered. Forcing every design through published variables and
component instances means a token change lands once and propagates
everywhere, exactly as `globals.css` does in code. Keeping code
authoritative for tokens and behavior, while letting Figma be
authoritative for proposed visuals and new screens, gives designers real
authorship without letting a picture dictate semantics. And routing the
design-first loop through Storybook — stories written from the frames
first, baselines regenerated from the real browser last — means "the
design is done" and "the tests pass" become the same statement, without
ever pretending a Figma export is a pixel baseline.
