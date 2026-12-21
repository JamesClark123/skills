---
name: redux-state
description: Use when creating or editing Redux Toolkit slices, reducers, or state, or when components and hooks dispatch actions or thunks: setState, status unions, logout reset, exported actions.
---

# Writing Redux State

Conventions for writing Redux Toolkit slices and state. They apply whenever
you create or edit a slice, a reducer, or any Redux state decision
(`setState` vs dedicated reducers, status unions, logout reset, exported
actions), and whenever a component or hook fires an action or thunk (usable
actions over `dispatch`).

These rules apply to every Redux Toolkit slice in the monorepo
(`src/packages/libs/`, the `web/` code of `src/packages/features/`, `src/apps/`). Folder layout, dynamic mounting
and the no-exported-store rule are in `rtk-query.md`. Component-side usage is
in `react-mvc-fc.md`.

## Simple state changes go through `setState`

Every slice gets one generic `setState` reducer that takes a partial of the
slice state and merges it in:

```ts
setState: (state, action: PayloadAction<Partial<FooSliceState>>) => {
  Object.assign(state, action.payload);
},
```

Use it for plain field assignments:
`dispatch(fooSliceActions.setState({ status: 'searching' }))`.

**Do not** add one-field setters such as `setStatus` or `setIsOpen`. They
duplicate `setState`, and each one is another action name for the next dev to
learn.

Examples: any slice under `src/packages/features/<feature>/src/web/model/slices/`.

## Dedicated reducers are for complex actions

Add a named reducer only when the action does more than set fields:

- it derives new state from the current state (merging, sorting, capping a list);
- it updates several fields that must change together to stay consistent;
- it guards a transition, e.g. `matchFound` only from `searching`;
- it operates on an entity adapter or a nested collection.

Name these after the intent (`startSearch`, `applyDeltas`), not the field.
`reset: () => initialState` is fine as a dedicated reducer.

## Dispatch through usable actions (where they exist)

Where the slice or feature exports usable actions, components and hooks fire
actions and thunks through the usable-action hooks, not `useDispatch` and
`dispatch(...)`. If the helpers don't exist in the codebase, fall back to the
feature's typed dispatch hook; don't add the helpers as a side effect of an
unrelated change:

```tsx
// Slice actions: `createUsableActions(slice.actions)`
const setState = liveSettingsSliceUsableActions.useSetState();
setState({ activeTab: 'general' });

// Thunks: `createUsableThunkActions({ ... })`; the runner unwraps, so it
// rejects when the thunk does
const enableStreamKey = streamKeyUsableThunkActions.useEnableStreamKey();
await enableStreamKey();
```

**Do not** write `const dispatch = useDispatch()` followed by
`dispatch(fooSliceActions.setState(...))` or
`dispatch(someThunk(arg)).unwrap()` in a Container or hook. The hooks give
each call site one stable callback with the payload typed from the reducer or
thunk, keep `dispatch` out of components, and read the same way everywhere.

- Export `<name>UsableThunkActions` from the feature's `model/thunks/index.ts`
  next to the thunks it wraps (e.g. `chat`, `stream-key`).
- If the helpers exist but a thunk does not fit `createUsableThunkActions`,
  fix the factory rather than falling back to `dispatch` at the call site.
- Plain `dispatch` stays fine where there is no component: thunks, listener
  middleware and tests.

Example: `src/packages/features/stream-key/src/web/containers/stream-key-tab-container.tsx`.

## Other conventions

- Type finite state as string-literal unions (`'idle' | 'searching'`), not
  hand-rolled `as const` enum objects.
- Reset session-scoped slices on `logout` in `extraReducers`.
- Export `<name>SliceActions` and `<name>SliceUsableActions`
  (`createUsableActions`) alongside the slice.
