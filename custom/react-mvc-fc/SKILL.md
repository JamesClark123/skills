---
name: react-mvc-fc
description: Use when writing or reviewing any React code: the MVC-FC layering (Components, Model, View, Container, Feature), where logic and state belong, and which layer may consume which.
---

# React Component Architecture (MVC-FC)

All React code in this monorepo follows the **MVC-FC** pattern:

```
Components → ( Model → View → Container ) → Feature ↺
```

It is ordinary **MVC** with a **C**omponent layer bolted on the front
and a **F**eature layer on the back. The cycle is closed: a Feature is
consumed like any other component, so Features can compose into pages
that are themselves consumed by larger Features. Each layer consumes
only the layer(s) below it, in the direction shown.

Inside an **app** (`src/apps/`), those pages are where the cycle lands:
a page composes Features into one screen, and a route module points a
URL at it. Both are governed by `react-routing.md` — see §"Where apps
pick this up" below.

## The five layers

### 1. Components (C)

Pure, presentational React elements. They consume **simple types**
(strings, numbers, booleans, plain callbacks) and produce visual output.
They have **no** connection to any store, network, or other outside
dependency — they are pure and reusable in any context.

- Named for **what they are**: a button is `Button`, a dialog is
  `Dialog`.
- Shared components live in the dedicated component library
  (`src/packages/components/`). Needing a component inside a feature is **rare**;
  Views cover almost every case. Only when a feature needs a bespoke
  component too specific to belong in the shared library may a
  `components/` directory exist inside that feature (see §"Feature
  folder layout").

### 2. Model (M)

The data representation backing everything. In React this is the
**Redux store** and everything that makes it stateful: slices, thunks,
middleware, actions, and selectors.

- The Model is the **single source of truth** for state. State that
  outlives a single render belongs in the Model, **not** in ad-hoc
  `useState`/context inside a Container.
- The Model is consumed **directly** by Views, Containers, and Features
  (via selectors / typed hooks) — as needed, wherever needed.
- Features that use Redux Toolkit / RTK Query MUST follow `rtk-query.md`
  for the Model's internal layout (`model/slices|thunks|middleware|selectors`
  plus a sibling `api/` directory), for not exporting a configured store,
  and for mounting every slice/middleware/api dynamically.

### 3. View (V)

Presentational components that are **not** pure. A View integrates with
the Model, consumes **business types**, and organizes base Components,
raw HTML elements, and other Views into a larger visual presentation.

- Named for what they represent, suffixed `View` (identifier
  `SystemDialogView`, file `system-dialog-view.tsx`).
- Views implement **presentation logic only** — never business logic.
- A View reads the Model **directly** for the state it needs. It does
  **not** receive Model state prop-drilled through a Container.
- A View never dispatches or mutates the Model. Changes go out through
  `onX` callbacks the Container provides.

### 4. Container (C)

Compositional components that take **little to no props** and arrange one
or more Views into a meaningful whole. Containers implement **business
logic** and tell their Views how to respond to user behavior.

- Named for what they represent, suffixed `Container` (identifier
  `SystemDialogContainer`, file `system-dialog-container.tsx`).
- The typical Container↔View relationship is the Container passing
  **callbacks** to the View for user actions.
- The Container is the only layer that mutates the Model, and it does so
  through usable actions (see §"Redux from components" below).
- A Container composes; it does not build markup. Keep its JSX flat (see
  §"Containers compose; keep their JSX flat").

### 5. Feature (F)

The crowning result of MVC-FC: a complete, user-facing capability
(e.g. an address picker, an auth surface). A Feature is essentially a
**pure, self-contained, drop-in** unit.

- Named for **what it is**: `AddressPicker` (`address-picker.tsx`). A
  feature package MAY export several feature components.
- Features consume **simple types** (numbers, strings — usually ids or
  similar), **never** large complex business objects. This is what keeps
  them drop-in.
- A Feature is consumed like a regular Component, closing the cycle.

**Simple vs business types.** A simple type is a primitive or a plain
value, like `number` or `string` (a user id, a description). A business
type is a domain shape, like `AddressInfo` or `Livestream`. Components and
Features take simple types at their edges, while Views and Containers work
with business types. A Feature takes `userId: number` and resolves the
`User` inside; its caller never builds the business object.

**Example.** An address picker starts from a text input Component. It has
its own Views for the presentational logic and its own Containers that
compose those Views (and other Containers) and hold the business logic. All
it exports is a simple `<AddressPicker />` that other features can drop in.

## Where apps pick this up

MVC-FC describes how a capability is built. An **app** (`src/apps/`)
consumes finished Features and arranges them into screens, using exactly
two more layers — both specified in `react-routing.md`:

- **Page** — one directory under the app's `src/pages/`, holding
  everything needed to set up and render one screen (usually: compose a
  Feature or two, plus that screen's own business logic). A page consumes
  Features, Components, and the Model directly, exactly as a Container
  does; it is the app-level composition of the cycle. Pages are
  **routing-agnostic**: they never import `react-router`, and navigation
  leaves a page as an intent callback.
- **Route** — one file under the app's `src/routes/`, corresponding to
  one URL under React Router's file convention. It configures the route
  and nothing else: which page renders, guards/redirects, mapping route
  params onto page props, and the framework's `meta`/`links`/loader
  exports.

The consumption direction extends accordingly and MUST NOT be inverted:

```
Components → ( Model → View → Container ) → Feature → Page → Route
```

## The rules that keep it honest (NON-NEGOTIABLE)

1. **Views MUST NOT consume Containers.** A Container using a View that
   in turn uses another Container creates confusing cycles. If you feel
   you need it, restructure. Views only reach for Components, other
   Views, and the Model.
2. **Containers MUST NOT prop-drill the Model into Views.** A View gets
   the Model it needs from the Model directly (selectors / hooks).
   Passing Model state Container→View contradicts MVC and is forbidden.
   Passing **callbacks** Container→View is expected and correct.
3. **The core MVC contract always applies.** C- and -F only extend it;
   they never relax it.
4. **Avoid prop-drilling callbacks through nested Views.** When a View
   nests many layers of Views, do not thread callbacks down by hand. Use
   a **React Context** for that subtree — this is the preferred method.
5. **Consumption direction is fixed:** Components → Views → Containers →
   Features, with the Model consumed directly by Views, Containers, and
   Features. Do not invert it.

## File and identifier naming

Component **identifiers** are `PascalCase` and carry the layer suffix
where one applies: `SignInFormView`, `SignInFormContainer`, `SignInForm`
(a Feature has **no suffix**). Per the monorepo file rule
(`naming-and-layout.md`, Rule IV — **all files and directories are
kebab-case**), the **file** that exports a Component, View, Container, or
Feature is the kebab-case form of that identifier:

| Layer     | Identifier              | File                          |
|-----------|-------------------------|-------------------------------|
| Component | `Button`                | `button.tsx`                  |
| View      | `SignInFormView`        | `sign-in-form-view.tsx`       |
| Container | `SignInFormContainer`   | `sign-in-form-container.tsx`  |
| Feature   | `SignInForm`            | `sign-in-form.tsx`            |
| Page      | `SignInPage`            | `sign-in-page.tsx`            |

Route modules are the one exception: their filenames are dictated by
React Router's flat-route convention (`_index.tsx`, `sign-in.tsx`,
`posts.$postId.tsx`) because the filename *is* the URL — see
`react-routing.md` and Rule IV's tool-mandated-names carve-out.

Every other file in the feature is kebab-case too, per Rule IV — hooks
and providers (`useAuth` → `use-auth.ts`, `AuthProvider` →
`auth-provider.tsx`) and Model data modules alike (`auth-slice.ts`,
`auth-thunks.ts`, `session-invalid-middleware.ts`).

## Test and story colocation

Tests and stories are colocated with the code they cover, each in its own
dedicated directory (never loose beside the source, never in a separate
top-level tree):

- **Unit / integration tests** live in a `__tests/` directory and mirror
  the filename of the code under test (`sign-in-form-view.tsx` →
  `__tests/sign-in-form-view.test.tsx`); see `naming-and-layout.md`.
- **Storybook stories** live in a `__stories/` directory, named
  `<component>.stories.tsx` (e.g. `__stories/sign-in-form.stories.tsx`).
  Visual-regression baselines land under
  `__stories/__screenshots__/` alongside them.

Files under `__tests/` and `__stories/` are exempt from the layering
consumption rules — they may import whatever layer they exercise.

## Feature folder layout

Within a feature package, React code lives in the `web/` runtime folder
(`src/web/`; see `repository-structure`, *Feature packages*, for `server/`
and `shared/`). Inside `web/`, organize by layer:

All files and directories kebab-case (Rule IV):

```
src/web/
  model/          # the Model — see rtk-query.md for RTK features:
    slices/       #   createSlice files
    thunks/       #   thunk groups
    middleware/   #   middleware
    selectors/    #   selector groups
    hooks.ts      #   typed useSelector/useDispatch + RootState/Dispatch
  api/            # RTK Query api(s) at top level, + graphql/ + generated/
  views/          # xxx-view.tsx        (presentation)
  containers/     # xxx-container.tsx   (business logic)
  hooks/          # custom hooks the Containers compose (coding-conventions.md)
  utils/          # pure helpers colocated with the feature (coding-conventions.md)
  components/     # OPTIONAL — only feature-specific bespoke components
  __tests/        # xxx.test.ts(x)  — unit/integration, colocated
  __stories/      # xxx.stories.tsx — Storybook, colocated
  xxx.tsx         # the drop-in Feature component(s) at the package root (no suffix)
  index.ts        # the `./web` entry point's public surface (pieces, NOT a store)
```

(A feature that does not use Redux Toolkit keeps a simpler `model/`; the
subfolder split above applies to RTK features per `rtk-query.md`.)

`model/`, `views/`, and `containers/` directories are the default
organization. A `components/` directory appears only for the rare
feature-local Component that is not generic enough for
`src/packages/components/`.

## App folder layout

An app package consumes finished Features rather than defining layers of
its own, so its `src/` is organized around pages and routes instead
(`react-routing.md` is authoritative):

```
src/
  pages/          # one directory per page, flat — no URL hierarchy here
    sign-in/
      sign-in-page.tsx
      index.ts
      __tests/    # sign-in-page.test.tsx
  routes/         # one file per route; the filename IS the URL
    _index.tsx
    sign-in.tsx
    __tests/      # sign-in.test.tsx (excluded from route discovery)
  routes.ts       # flatRoutes() config
  root.tsx        # document shell + app-wide providers only
```

## Canonical example

`src/packages/features/auth/src/web/` (the `@tms/feature-auth/web` entry point) is the
reference implementation:

- **Model** — `model/` (RTK layout per `rtk-query.md`):
  `slices/auth-slice.ts` holds the session state (`status` + `account`);
  `thunks/auth-thunks.ts` holds `signUp`/`signIn`/`logOut`/`refreshSession`;
  `middleware/session-invalid-middleware.ts`; `selectors/auth-selectors.ts`;
  `hooks.ts` exposes the typed hooks. The RTK Query api lives under
  `api/`. Session state lives here, not in React state — and the
  feature exports no store (its provider mounts the pieces dynamically).
- **Views** — `views/sign-in-form-view.tsx`, `sign-up-form-view.tsx`:
  pure presentation over `@tms/components-react` primitives, receiving a
  single `onSubmit` callback.
- **Containers** — `containers/sign-in-form-container.tsx`,
  `sign-up-form-container.tsx`: drive the Model via `useAuth()` and own the
  on-success behavior.
- **Features** — `sign-in-form.tsx`, `sign-up-form.tsx`: the drop-in
  `SignInForm`/`SignUpForm` exported from `index.ts`.
- **Tests / stories** — `__tests/*.test.ts(x)` and
  `__stories/*.stories.tsx`, colocated in their dedicated
  directories.

`src/apps/web/` is the reference implementation of the app-side layers:
`src/pages/sign-in/sign-in-page.tsx` composes that feature's `SignInForm`
and raises an `onSignUpRequested` intent, and `src/routes/sign-in.tsx`
guards the URL and turns that intent into a navigation.

## Views and Containers stay inside their feature

As a general rule, Views and Containers aren't used outside the feature
directory they're defined in. Other features and apps consume the feature
through its Feature components and public API (`index.ts`). They don't
import its Views or Containers. If another feature needs a feature's UI,
export it as a Feature component.

There are exceptions, but only make one when you're specifically told to.
Don't add a View or Container to a feature's `index.ts` exports, or import
one across features, on your own initiative.

## Prop or store value? Good vs bad prop drilling

The core MVC contract is a triangle (`m → c → v → m`), not a pipeline
(`m → c → v`). So before you add a prop to a View, ask: **does this prop
need business logic to create, or is it just a store value?**

- **Just a store value → bad prop drilling.** Remove the prop and have the
  View select it directly.
- **Needs business logic → good prop drilling.** Callbacks that dispatch,
  values computed from several sources, and anything else the Container had
  to work out belong in props.

```tsx
export interface SlowChatSettingsViewProps {
  onChangeSlowMode: (seconds: number) => void; // business logic → prop
}

export const SlowChatSettingsView = React.memo(
  ({ onChangeSlowMode }: SlowChatSettingsViewProps) => {
    // plain store values → the View selects them itself (a short inline
    // selector is fine; see rtk-query.md §1 for when to extract one)
    const slowModeSeconds = useSelector(
      (state: ChatRootState) => state.livestreamSettingsSlice.slowModeSeconds,
    );
    // ...
  },
);
```

Example: `src/packages/features/chat/src/web/views/slow-chat-settings-view.tsx`.

## Containers compose; keep their JSX flat

Containers are **compositional**. They shouldn't render a substantial
amount of JSX. What a Container usually returns is **one `div` wrapping a
series of Components, Views and other Containers**, and the structure of
that output should be **as flat as possible**. Once a Container's JSX
starts to nest, that is a bad sign. The markup belongs in a View (or a new
View), and the Container should only compose it.

```tsx
// Prefer: one wrapper, a flat list of Views and Containers
return (
  <div className="flex flex-col gap-2">
    <AddressSearchView query={query} onChangeQuery={onChangeQuery} />
    <AddressResultsView results={results} onSelect={onSelect} />
    <AddressMapContainer selected={selected} />
  </div>
);

// Not: layout and markup built up inside the Container
return (
  <div className="flex flex-col gap-2">
    <div className="flex items-center justify-between">
      <h3>{t('address:title')}</h3>
      <div className="flex gap-1">
        <TextInput value={query} onChange={onChangeQuery} />
        <Button onClick={onClear}>{t('address:clear')}</Button>
      </div>
    </div>
    <ul>
      {results.map((result) => (
        <li key={result.id}>{/* ... */}</li>
      ))}
    </ul>
  </div>
);
```

When you reach for nested elements, a list rendered with `map`, headings or
styling markup in a Container, move that JSX into a View and pass it the
values and `onX` callbacks it needs. A fragment instead of the `div` is
fine when the Container needs no wrapper.

Example: `src/packages/features/viewer-list/src/web/containers/viewer-list-container.tsx`
(a View and a Container side by side, nothing else).

## Upstream stores

A feature often depends on an upstream feature's slice. Moderation depends on
the livestream slice, and chat reads `livestreamSlice`. A View may read an
upstream store directly. Heavy use is a signal to stop and pick one of
these:

1. **Extract a Feature component.** If the View is rebuilding UI or logic
   that belongs to the upstream feature, that feature should export it as a
   Feature component.
2. **Make it a computed value.** If the upstream value is only an input to
   another value, compute it in this feature's Container and pass it down as
   a prop. That counts as good prop drilling.

## Check what a component already does before you build around it

Before you use, wrap or change a component (a base Component, View,
Container or Feature component), open it and read what it already does:
what it renders, what state it owns, what it reads from the store, which
actions it fires, and what it handles for its caller (closing itself,
loading and disabled states, errors, keyboard and focus, analytics, empty
states, validation). **Do not rebuild behaviour the component already has
or already handles.** Duplicated behaviour runs twice, drifts out of sync
with the component, and hides which layer actually owns it.

`OkCancelDialog` (`src/packages/components/ok-cancel-dialog.tsx`) is
an example. Its Cancel button calls `onCancel` and then closes the dialog
itself, the confirm button submits a form (so Enter confirms), confirm is
disabled while `isLoading`, and `error` renders inline while the dialog stays
open. A caller that also calls `onOpenChange(false)` in its `onCancel`, adds
its own Enter key handler or disables the button a second way is recreating
what the dialog already does.

If the component almost does what you need, extend it (a new prop or
variant) rather than layering the behaviour on from outside. If its
behaviour is wrong, fix it in the component so every caller gets the fix.

### Describe the behaviour at the head of component files

So the next reader can tell what a component does without tracing it, every
component file starts with a short comment that describes its behaviour.
Put it at the top of the file, above the imports:

```tsx
/**
 * OkCancelDialog: a confirm dialog with Cancel and Confirm buttons.
 * - Cancel calls `onCancel`, then closes the dialog via `onOpenChange(false)`.
 * - Confirm submits the form (Enter confirms) and calls `onOk`. The dialog
 *   does not close itself on confirm; the caller closes it when done.
 * - Confirm is disabled while `isLoading`; `error` shows inline and the dialog
 *   stays open so the user can retry or cancel.
 * - Both buttons fire the analytics events they are given (`null` opts out).
 */
import type { AnalyticsEventDescriptor } from '@tms/ts';
// ...
```

- Say **what it does and handles**, not how it is coded: what it renders,
  the state it owns or reads, the actions it fires, and anything a caller
  must not redo (or must still do itself).
- Keep it to a few lines. Per-prop detail belongs in JSDoc on the props.
- Add one when you create a component file, and when you change a component
  that doesn't have one yet. When you change what a component does, update
  its comment in the same change.
- Read it first, but don't trust it over the code. If the comment and the
  code disagree, fix the comment.

## Import hooks by name

Import hooks and other React APIs by name from `react` and call them
directly:

```tsx
import React, { useCallback, useEffect, useState } from 'react';

export const FooContainer = React.memo(() => {
  const [isOpen, setIsOpen] = useState(false);

  useEffect(() => {
    // ...
  }, []);
  // ...
});
```

**Do not** write `React.useEffect`, `React.useState`, `React.useCallback`
and so on, or `import * as React from 'react'` just to reach the hooks.
Named imports are what most of the codebase uses, and one style per file
keeps it easy to scan. `React.memo` and React types (`React.ReactNode`,
`React.FormEvent`) through the default import are fine.

When you touch a file that still uses `React.useX`, convert the whole file
rather than mixing the two styles.

Example: `src/packages/features/stream-key/src/web/containers/stream-key-tab-container.tsx`.

## Give every memoized component a `displayName`

Components here are `React.memo` wrapped around an arrow function, which has
no name of its own. Without a `displayName` the component shows up as
`Anonymous` / `Memo` in React DevTools, in the component stack of a React
error, and in error-reporting breadcrumbs. Set it right after the
component, with the same name as the export:

```tsx
export const StreamKeyRequestFormView = React.memo(
  ({ reason, onSubmit }: StreamKeyRequestFormViewProps) => {
    // ...
  },
);

StreamKeyRequestFormView.displayName = 'StreamKeyRequestFormView';
```

This applies to Views and Containers alike, and to any other memoized or
`forwardRef` component. It was meant to be a convention from the start, so many older components still lack it. Add it to every
new component and to existing ones as you change them; don't open a PR just
to backfill it.

Examples: `src/packages/features/stream-key/src/web/views/stream-key-request-form-view.tsx`,
`src/packages/features/stream-key/src/web/containers/stream-key-tab-container.tsx`.

## Redux from components: prefer usable actions where they exist

Where the slice or feature exports usable actions, prefer them over raw
`dispatch`. Containers and hooks fire slice actions through the slice's
`<name>SliceUsableActions` (`createUsableActions(slice.actions)`) and thunks
through the feature's `<name>UsableThunkActions`
(`createUsableThunkActions({ ... })`), not `useDispatch` and `dispatch(...)`:

```tsx
// Prefer, when the usable action exists
const setState = liveSettingsSliceUsableActions.useSetState();
const enableStreamKey = streamKeyUsableThunkActions.useEnableStreamKey();

setState({ activeTab: 'general' });
await enableStreamKey(); // unwrapped: rejects when the thunk does

// Otherwise: the typed dispatch hook from the feature's model/hooks.ts
const dispatch = useAppDispatch();
dispatch(liveSettingsSliceActions.setState({ activeTab: 'general' }));
await dispatch(enableStreamKey()).unwrap();
```

The usable-action hooks give each call site one stable, typed callback and
keep `dispatch` out of components. Before you reach for the typed dispatch
hook, check whether the slice or feature already exports a usable action for
what you want. If it does, use it. If the usable-action helpers don't exist
in the codebase yet, the typed dispatch hook is the fallback; don't invent
the helpers as a side effect of an unrelated change.

Raw `dispatch` is also the right tool where there is no component to hook
into, or a hook can't be called: thunks, listener middleware, tests and story
decorators that seed the store. See `redux-state.md` § "Dispatch through
usable actions" for the full rules.

Views read store values with `useSelector` (see "Prop or store value?"
above) but never dispatch: they fire `onX` props.

## Related

- `redux-state.md` for slices, reducers and usable actions.
- `rtk-query.md` for the Model's folder layout and dynamic mounting.
- `testing-discipline.md` for component and Container tests.
- `coding-conventions.md` for file size, nested functions and composing hooks.

## Rationale

MVC-FC gives every React package the same predictable shape. Pinning
the Model as the single source of truth (and forbidding Model
prop-drilling) keeps state flow legible and stops "which copy of this
data is authoritative?" bugs. Separating presentation (Views) from
business logic (Containers) means visual changes and behavioral changes
touch different files, keeping diffs and reviews focused. Making
Features pure, simple-typed drop-ins means a completed capability can be
reused across pages — and re-composed into larger Features — without
dragging its internals along. Standardizing the layering across the
monorepo makes any React package navigable on sight, exactly as the
Repository Structure and Naming rules do for the tree as a whole.
