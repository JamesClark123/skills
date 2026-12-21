---
name: coding-conventions
description: Use whenever writing, editing, refactoring, or reviewing any code: file length limits and splitting long files, no nested function definitions, keeping functions flat, and extracting helpers.
---

# Coding Conventions

General code cleanliness rules that apply to every coding task in this
monorepo, in any language or layer: file length limits (200–300 lines ideal,
400 hard cap) and how to split a file that is too long (pure functions into
a colocated `utils/` folder, React code split by MVC-FC role), no nested
function definitions (in React, compose custom hooks instead of inline effect
and callback bodies), and keeping functions flat and readable by extracting
blocks into well-named helpers. They apply whenever you write, edit or
refactor any code, and when you review code in a PR.

These rules apply to every file you write or change in the monorepo
(`src/*`, scripts and tests). Topic rules add to them: `react-mvc-fc.md`,
`redux-state.md`, `rtk-query.md` and `testing-discipline.md`.

## Keep files short

Aim for **200–300 lines** per file. **400 lines is the hard cap.** When a
file reaches these limits, split it. Don't keep growing it.

How to split depends on what the code is:

- **Pure functional code** (no React, no store access, no side effects) moves
  to a `utils/` folder colocated with the file that uses it:

  ```
  thunks/
    create-random-cohost-thunk.ts
    utils/
      send-with-timeout.ts
      log-random-cohost-failure.ts
  ```

- **React code** is split along the MVC-FC roles in `react-mvc-fc.md`:
  - A View that is too long is split into smaller Views.
  - A Container that is too long has its business logic moved into
    reusable hooks (`hooks/`), so the Container only composes.
  - A slice or thunk file that is too long is split as described in
    `redux-state.md` and `rtk-query.md`, with shared logic pulled out into
    helpers.

Test files and generated code (GraphQL codegen, gRPC output) are exempt.

When you edit a file that is already over the cap, don't make it longer.
Split it as part of your change, or at least move out the code you're
adding.

## No nested function definitions

Don't define a function inside another function. Define it at module scope,
next to the function that uses it, and pass in whatever it needs as
arguments.

```ts
// Don't
const syncCohost = (state: State) => {
  const toVariables = (ids: string[]) => ({ ids, livestreamId: state.id });
  // ...
  return send(toVariables(state.cohostIds));
};

// Do
const toVariables = (ids: string[], livestreamId: string) => ({ ids, livestreamId });

const syncCohost = (state: State) => send(toVariables(state.cohostIds, state.id));
```

Module-scope helpers have names, can be tested on their own, can move to
`utils/` when the file grows, and keep the outer function readable from top
to bottom.

### Inline callbacks

Short inline callbacks passed directly as an argument are fine, such as
`items.map((item) => item.id)` or a thunk's payload creator. When one grows
beyond a few lines, move its body to a named helper and call that.

### React: compose hooks

In components, the same rule is met by composing hooks. A component doesn't
write `useEffect`, `useCallback` or `useMemo` bodies inline. Each piece of
behavior goes in a custom hook named for what it does, and the component
calls that hook:

```tsx
// Don't
export const ChatPanelContainer = React.memo(() => {
  const livestreamId = useSelector(selectLivestreamId);

  useEffect(() => {
    if (!livestreamId) {
      return;
    }
    const subscription = subscribeToChat(livestreamId);
    return () => subscription.unsubscribe();
  }, [livestreamId]);

  const onSend = useCallback(
    (text: string) => {
      // ...validation, analytics, dispatch...
    },
    [livestreamId],
  );

  return <ChatPanelView onSend={onSend} />;
});

// Do
export const ChatPanelContainer = React.memo(() => {
  useChatSubscription();
  const onSend = useSendChatMessage();

  return <ChatPanelView onSend={onSend} />;
});
```

Inside the custom hook, the callback handed to the React primitive is the
one unavoidable nested function. Keep it a line or two that calls
module-scope helpers:

```ts
const subscribeWhileLive = (livestreamId: string | null) => {
  if (!livestreamId) {
    return undefined;
  }
  const subscription = subscribeToChat(livestreamId);
  return () => subscription.unsubscribe();
};

export const useChatSubscription = () => {
  const livestreamId = useSelector(selectLivestreamId);
  useEffect(() => subscribeWhileLive(livestreamId), [livestreamId]);
};
```

Custom hooks go in the feature's `hooks/` folder. Like any other hook, they
can be tested on their own, reused, and combined into larger hooks.

## Keep functions flat and readable

**Flat** means as few levels of indentation as possible and no blocks of
sub-routine logic in the middle of a function's flow. **Readable** means
the body reads almost like plain English. Someone skimming it should be able
to say "reject on this case, make the network request, log the failure,
handle the error", one line per step.

To get there:

- **Extract each block into a named helper.** An `if` with several lines in
  it, a `setTimeout` with its own logic, or a branching log call should each
  become one call to a function whose name says what it does.
- **Return early.** Handle the invalid cases first with a guard (`if (!x)
  return ...`), then write the main path without wrapping it in an `else`.
- **Name helpers for intent, not mechanics.** Use `refetchIfStale(...)`, not
  `maybeInvalidate(...)`, and `logActionFailure(...)`, not `doLog(...)`.

### Example

This thunk payload creator, from
`src/packages/features/random-matching/src/web/model/thunks/create-random-cohost-thunk.ts`,
isn't bad. But the timeout set-up, the log-level choice and the stale-state
refetch are all written out inline, so the actual steps are hard to see:

```ts
async (_, { dispatch, getState, rejectWithValue }) => {
  const gated = selectGatedVariables(getState());

  if (!gated) {
    return rejectWithValue({ code: 'invalid_state' });
  }

  isInFlight = true;
  let isGivenUpOn = false;
  let timeout: ReturnType<typeof setTimeout> | undefined;

  try {
    const request = send(gated.variables, dispatch);
    timeout = setTimeout(() => {
      isGivenUpOn = true;
      request.abort();
    }, RANDOM_COHOST_ACTION_TIMEOUT_MS);

    await request.unwrap();
  } catch (error) {
    const code = toRandomCohostErrorCode(error);

    log[code === 'schema_unavailable' ? 'warn' : 'error'](
      `random_cohost_${action}_failed`,
      { code, error, livestreamId: gated.livestreamId },
    );

    if (code === 'invalid_state' || isGivenUpOn) {
      dispatch(graphqlApi.util.invalidateTags(['RandomCohostState']));
    }

    return rejectWithValue({ code });
  } finally {
    clearTimeout(timeout);
    isInFlight = false;
  }
},
```

With each block extracted into a module-scope helper (or `utils/`), the
body reads as its steps: gate, send with a timeout, and on failure log,
refetch if stale, and reject.

```ts
async (_, { dispatch, getState, rejectWithValue }) => {
  const gated = selectGatedVariables(getState());
  if (!gated) {
    return rejectWithValue({ code: 'invalid_state' });
  }

  isInFlight = true;
  const request = sendWithTimeout(send(gated.variables, dispatch));

  try {
    await request.unwrap();
  } catch (error) {
    const code = toRandomCohostErrorCode(error);
    logActionFailure(action, code, error, gated.livestreamId);
    refetchIfStale(dispatch, code, request.isGivenUpOn());
    return rejectWithValue({ code });
  } finally {
    request.clearTimeout();
    isInFlight = false;
  }
},
```

A guard that has to `return` from the outer function (like the
`rejectWithValue` above) can't move into a helper, because the helper's
`return` wouldn't end the outer function. Keep it as a short early return
at the top instead. That still counts as flat.
