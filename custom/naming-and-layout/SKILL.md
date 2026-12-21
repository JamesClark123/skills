---
name: naming-and-layout
description: Use when naming files, directories, types, variables, constants, or workspace packages (@tms/...), or when placing source, dist, and test files (__tests/ colocation) (Rule IV).
---

# Rule IV: Consistent Naming and File Layout

Naming MUST follow these conventions across all packages:

- **Files: `kebab-case`**, always (e.g., `user-repo.ts`, `auth-slice.ts`,
  `use-auth.ts`, `button.tsx`). This includes React component files: the
  file is the kebab-case form of the exported identifier, including the
  layer suffix where one applies (`Button` → `button.tsx`,
  `SignInFormView` → `sign-in-form-view.tsx`, `SignInFormContainer` →
  `sign-in-form-container.tsx`, `SignInForm` → `sign-in-form.tsx`). A
  Feature component has **no suffix** (`SignInForm`, not
  `SignInFormFeature`). Hooks, providers, and Model modules (slices,
  thunks, middleware, selectors) follow the same rule (`useAuth` →
  `use-auth.ts`, `AuthProvider` → `auth-provider.tsx`). Identifiers inside
  the files keep their own casing (see below).
- **Directories: `kebab-case`** (e.g., `demo-service/`, `test-support/`,
  `user-auth/`).
- **Exception — tool-mandated names.** Files whose names are dictated by
  a tool or ecosystem convention keep those exact names and are NOT
  renamed: `package.json`, `tsconfig.json`, `*.config.ts`
  (`vite.config.ts`, `vitest.config.ts`, `react-router.config.ts`),
  `docker-compose.yml`, `nginx.conf`, `README.md`, `.env*`, dotfiles, and
  framework config directories (`.storybook/`). Special colocation
  directories keep their fixed names too: `__tests/`, `__stories/`,
  `__screenshots__/`.
- **Exception — React Router route modules.** Inside an app's
  `src/routes/` directory the filename *is* the URL, so route modules
  follow React Router's flat-route convention verbatim — `_index.tsx`,
  `sign-in.tsx`, `posts.$postId.tsx`, `root.tsx`, `routes.ts` — rather
  than the kebab-case rule. See `react-routing.md`. Pages
  under `src/pages/` are NOT exempt: they are ordinary component files
  (`sign-in-page.tsx`) in kebab-case directories (`pages/sign-in/`).
- TypeScript types, interfaces, classes, and React components: `PascalCase`.
- Variables, functions, and methods: `camelCase`.
- Constants exported at module top level and intended as immutable
  configuration: `UPPER_SNAKE_CASE`.
- Workspace package names: `@tms/<kebab-name>`. The on-disk location of
  each package is governed by the **Repository Structure** rule
  (`src/<category>/<name>/`, or `src/packages/<category>/<name>/` for
  publishable packages); package names need not encode the category,
  except feature packages, which are named `@tms/feature-<name>`.

Each package MUST keep source under `src/` and emitted output under `dist/`.
Test files MUST sit next to the code they cover, located in a `__tests/`
subdirectory of that code's directory (e.g., `pkg/src/foo.ts` ↔
`pkg/src/__tests/foo.test.ts`). The `__tests/` directory mirrors the
filename of the code under test (`foo.ts` → `foo.test.ts`). Storybook
stories follow the same colocation pattern in a sibling `__stories/`
directory (`foo.tsx` → `__stories/foo.stories.tsx`); stories MUST NOT sit
loose beside the components they cover. A test/story mirrors the source filename (`sign-in-form.tsx` →
`__tests/sign-in-form.test.tsx`, `__stories/sign-in-form.stories.tsx`; the
matching visual-regression baseline directory is likewise
`__stories/__screenshots__/sign-in-form.stories.tsx/`). Packages MAY document and justify
a different layout in their README, but the default across the monorepo
is the `__tests/` / `__stories/` colocation pattern.

**Rationale**: Predictable layout makes the monorepo navigable without
tooling assistance and prevents per-package drift as the codebase grows.
