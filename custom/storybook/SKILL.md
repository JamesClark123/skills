---
name: storybook
description: Use when writing or changing Storybook stories or story files (meta.title, story exports, viewport/theme visual stories, app page stories), handling visual-regression baselines or Figma design references, or implementing a design pulled from Figma story-first.
---

# Storybook as the Executable Design

This rule governs the Storybook side of design work in this monorepo: what
Storybook is responsible for, how story files and exports are shaped so
they can be mirrored in Figma, and the story-first loop used to implement a
design. The Storybook test modes themselves are owned by
`testing-discipline`; everything on the Figma side (files, pages, layout,
manifest, sync workflows) is owned by `figma`.

Storybook remains the **only** executable description of a component's
appearance and behavior. Figma is where that appearance is *designed* and
*reviewed*; it never becomes a test runner, and it never replaces a
Storybook mode.

## 1. Stories are the unit of design

Every visual surface that is designed in Figma is described in code by a
story file, and the `figma` skill mirrors story files and exports
mechanically:

| Storybook | Figma (see `figma`) |
|-----------|---------------------|
| A story file (`__stories/X.stories.tsx`) | One row on the file's main page, labelled exactly `meta.title` |
| A story export (`export const Default`) | One frame in that row, named exactly the export identifier |

- **One story file, one concern.** A story file covers exactly one
  component, one view, one feature, or one screen, and its `meta.title`
  (`Components/Button`, `Auth/SignInForm`) is the name the design is filed
  under on both sides.
- **Export order is layout order.** Figma lays a row's frames out
  left-to-right in export order, so exports are ordered deliberately.
- Because the mapping is 1:1, a design variant that has no story has
  nowhere to live. Responsive or themed variations MUST be expressed as
  additional **story exports** (`VisualMobileLight`, `VisualTabletDark`)
  rather than as extra Figma frames, suffixed frame names, or Figma-only
  variants.
- For an interaction story, the Figma frame depicts the state the `play`
  function asserts, so the interaction story's name and assertions MUST
  make that end state unambiguous.
- Renaming a story export or a `meta.title` is a two-sided operation: the
  matching Figma row/frame MUST be renamed in the same sync (see `figma`).

## 2. Viewport stories

The visual-regression stories that `testing-discipline` requires per
viewport category are what put the supported sizes on the Figma canvas:

- A `Visual<Category><Theme>` story renders at that category's
  representative viewport in `@tms/storybook/viewports` — 390px for
  `mobile`, 768px for `tablet`, 1440px for `desktop`.
- Within a story file, visual exports MUST be ordered **narrow-to-wide,
  light before dark within each category**, so reading the Figma row
  left-to-right reads the design responsively.
- A package MUST NOT have visual stories for a viewport category it does
  not target: `@tms/web` takes `WEB_VIEWPORTS`, so it has tablet and
  desktop stories and no mobile story. Supporting a new size starts here —
  the package widens its viewport set in code, which produces the story,
  which produces the Figma frame.
- The viewport catalogue lives in `@tms/storybook/viewports`. A viewport
  is added there and pushed to Figma, never invented on the Figma side.

## 3. App pages have stories too

An app's screens are story-able because pages are routing-agnostic per
`react-routing`; there is no exemption:

- Each app page directory (`src/pages/<page>/`) has a colocated story,
  `src/pages/<page>/__stories/<page>-page.stories.tsx`, titled
  `Pages/<PageName>`.
- An app page pulled from Figma MUST land in code with that colocated
  story, which then becomes the authoritative mapping for the Figma row.
- `@tms/web` runs its Storybook on port 6009.

## 4. Design references vs. visual baselines

- Screenshots pulled from Figma are **design references** and live at
  `__stories/__figma__/<file>.stories.tsx/<Export>.png`, mirroring the
  `__screenshots__/` layout. They are for review only.
- **A Figma export MUST NOT be committed as a visual-regression
  baseline** under `__stories/__screenshots__/`. Baselines are
  byte-comparable renders produced by the real browser; a Figma export
  differs in font rasterization, anti-aliasing, and subpixel layout far
  beyond `expectVisualMatch`'s 1% tolerance. Seeding a baseline from
  Figma either fails permanently or forces the tolerance so wide the gate
  stops detecting regressions.
- A running story can be captured for Figma via its iframe URL
  (`http://localhost:6006/iframe.html?id=<story-id>`); see `figma` for how
  that capture may be used.
- Stories run on fixtures and MSW handlers. Never substitute production
  data, real user records, or credentials "for realism" — anything a story
  renders may be pushed to Figma and published to everyone with file
  access.

## 5. The story-first implementation loop

When a design pulled from Figma (see `figma`, Workflow B) is implemented,
the goal state is explicit: **the design is the spec, and the Storybook
suite goes green when the code matches it.**

1. **Commit the design references** under `__stories/__figma__/` (§4).
2. **Write the stories first.** Create or rename story exports so they
   match the design's frames 1:1, and write the assertions the design
   implies: structure and roles, accessibility expectations, and the
   interaction end states the frames depict. At this point the suite MUST
   be **red** — a green suite here means the stories assert nothing new.
3. **Delete stale baselines** for every changed story
   (`__stories/__screenshots__/<file>.stories.tsx/<name>-*.png`) so old
   pixels cannot pass for new design.
4. **Implement** the component/page until `pnpm test:unit` is green on
   everything except the visual mode.
5. **Regenerate baselines** (`pnpm test:unit -- --update`) and review the
   regenerated PNG against the committed `__figma__` reference. The PR
   MUST show both; a reviewer confirms they depict the same design. This
   comparison is a human/agent judgement, deliberately not an automated
   pixel gate.

## 6. Test modes are never relaxed for a design

Storybook's test modes are never relaxed to accommodate a design. "Figma
looks right" is not a reason to skip a snapshot, drop an a11y assertion,
or widen a visual tolerance; if the design cannot pass the a11y mode, the
**design** changes.

## Rationale

Routing design work through Storybook — stories written from the design
first, baselines regenerated from the real browser last — means "the
design is done" and "the tests pass" become the same statement, without
ever pretending a Figma export is a pixel baseline. Keeping one story file
per concern and one export per state is what lets the Figma side mirror
code mechanically instead of by memory.
