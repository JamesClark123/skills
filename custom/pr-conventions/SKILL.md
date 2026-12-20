---
name: pr-conventions
description: Use when opening, splitting, stacking, linking, restacking, or merging PRs: functional PRs capped at 400 changed lines plus one non-functional PR (tests, docs, stories) on top.
---

# PR Conventions

Every change pushed to GitHub for review goes up as a **stack of PRs**,
with functional code first (at most 400 changed lines per PR, 200 ideal;
larger work is split into several stacked functional PRs) and one
non-functional PR on top for tests, docs, stories and other non-functional
changes. This rule covers what counts as functional, how to stack and link
the PRs, and how the stack is merged. It applies whenever you push a change
for review, open or restack a PR, or decide how to split a branch into PRs.
Commit and push mechanics are in `git-conventions.md`.

```
main
 └─ PR 1  functional        (the change itself)
     └─ PR 2  functional    (only if PR 1 would be over 400 lines)
         └─ PR 3  non-functional  (tests, docs, stories, …)
```

## Split functional from non-functional

The bottom of the stack has **only the functional code** the change needs.
Everything else goes in **one non-functional PR on top**.

| Functional | Non-functional |
|---|---|
| Source code that changes behavior: components, Views, Containers, hooks, slices, thunks, middleware, utils, backend and service code | Tests (everything under `__tests/`, e2e packages) |
| Types, constants and copy/localization strings the code uses | Test helpers, fixtures, mocks, MSW handlers |
| GraphQL operations and the codegen output they produce | Storybook stories (`__stories/`) |
| Dependency changes the code needs (`package.json`, lockfile) | Docs: `README.md`, `AGENTS.md`, `docs/`, rule files, release notes |
| | Refactors, renames and formatting that don't change behavior |

Comments in functional code stay with that code.

All the repo's rules (Rule V checks, the 90% coverage thresholds in Rule VI,
and the rest) apply to the **stack taken together**, not to each PR in
isolation. A functional PR on its own may fail CI only because the tests are
missing, for example the coverage rule. That's expected. Note it in the PR
description so reviewers don't block on it. A failure for any other reason
(type errors, lint, a broken build) still has to be fixed in the functional
PR. The stack as a whole MUST pass every check before it reaches `main`; see
"Merging the stack".

## Keep functional PRs small

A functional PR should be **about 200 changed lines**, and **400 is the hard
cap**. Changed lines are additions plus deletions in the functional files,
excluding generated code and the lockfile. Check with:

```bash
git diff --stat <base>...HEAD -- . ':!**/generated/**' ':!pnpm-lock.yaml'
```

Over 400, split the functional work into several stacked functional PRs.
Each one should be a coherent step that builds and type-checks on its own,
for example: types and slice, then thunks and middleware, then the Views
and Containers that use them. The single non-functional PR still sits on
top of the whole stack.

The non-functional PR has no size cap.

## Stack every associated PR

All PRs for one change are stacked. Each PR's base is the branch of the PR
below it, and only the bottom PR targets `main`:

```bash
git checkout -b <user>/<ticket>-<slug>            # PR 1, functional
gh pr create --base main --title "..." --body "..."

git checkout -b <user>/<ticket>-<slug>-tests      # PR 2, non-functional
gh pr create --base <user>/<ticket>-<slug> --title "..." --body "..."
```

In every PR description:

- Say where it sits, for example "1 of 2 (functional)" or "2 of 2
  (tests and docs)".
- Link the other PRs in the stack.
- In functional PRs, note that the tests are in the PR on top and that
  missing-test CI failures are expected.

When a lower PR changes during review, rebase the PRs above it onto it so
the stack stays current.

## Merging the stack

Once **every** PR in the stack is approved, merge from the top down. **Every
merge is a squash merge**, so each PR stays one commit (`git-conventions.md`):

1. Squash-merge the top PR into the branch of the PR below it.
2. Repeat until everything has been merged into the bottom PR.
3. Squash-merge the bottom PR into `main`. It now holds the whole change and
   passes CI with the tests included, as one commit.

Equivalently, the whole stack may be squashed and merged into `main` in a
single step once the stack as a whole passes the rules above.

Don't merge the functional PR into `main` on its own, before the tests
are approved.
