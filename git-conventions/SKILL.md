---
name: git-conventions
description: Use whenever committing, pushing, amending, or updating a branch that is or will be a PR: one commit per PR, amend plus --force-with-lease, addressing review feedback, fixing CI, restacking.
---

# Git Conventions

Every PR has exactly one commit. Updating a PR means amending that commit
(`git commit --amend`) and force-pushing it with `--force-with-lease`, not
pushing a new commit on top. This applies whenever you commit, push or
update a branch that is or will be a PR, including addressing review
feedback, fixing CI and restacking stacked PRs.

## One commit per PR

Each PR has **a single commit**. The commit is the whole change, and its
message describes the whole PR.

When you **update a PR** (review feedback, a CI fix, a rebase), **amend that
commit** rather than pushing a new one:

```bash
git add -A
git commit --amend             # or --amend --no-edit to keep the message
git push --force-with-lease    # the amended commit replaces the old one
```

- Don't push follow-up commits such as "address review" or "fix CI".
- When you amend, update the commit message if the change it describes has
  changed.
- Use `--force-with-lease`, never a bare `--force`. It refuses to overwrite
  the branch if someone else pushed to it since you last fetched.
- If a branch already has more than one commit, squash it into one before
  you push: `git reset --soft $(git merge-base origin/<base> HEAD)`, where
  `<base>` is the PR's base branch (`main`, or the PR below it in a stack),
  then commit once.

## Stacked PRs

Stacked PRs (`pr-conventions.md`) follow the same rule: each PR in the
stack is one commit on top of the PR below it. After you amend a lower PR,
rebase each PR above it onto the new commit so it stays a single commit on
top, then force-push it with `--force-with-lease`:

```bash
git rebase --onto <lower-branch> <old-lower-commit> <upper-branch>
git push --force-with-lease
```

## Merging

Every merge is a **squash merge**, including the merges that fold a stack
into its bottom PR (`pr-conventions.md` § "Merging the stack"). A PR
therefore stays one commit before and after it lands.

## Related

- `pr-conventions.md` for how changes are split into PRs.
