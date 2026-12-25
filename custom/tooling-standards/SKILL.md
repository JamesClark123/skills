---
name: tooling-standards
description: Use when choosing, adding, or replacing tooling: pnpm, Biome, TypeScript, Vitest, Storybook, MSW, Playwright, Zod, dotenv, Docker, Husky, .editorconfig, or line-ending settings.
---

# Tooling Standards

The following tools are the canonical implementations of the project rules.
Substitutions require a constitution amendment (see `.specify/memory/constitution.md`
Governance section):

- **Package manager**: pnpm with workspaces. Lockfile (`pnpm-lock.yaml`) MUST
  be committed.
- **Formatter**: Biome, configured by a single `biome.json` at the
  workspace root. Per-package overrides are discouraged; use them only when
  a package's ecosystem demands it (e.g., a generated file pattern that
  must be excluded).
- **Linter**: Biome (same `biome.json`). The formatter and linter MUST be
  configured as a single Biome installation — separate `prettier` and
  `eslint` toolchains MUST NOT be reintroduced without an amendment.
- **Type checker**: TypeScript with `"strict": true`. Each package MUST
  have a `tsconfig.json` (it MAY extend a shared base).
- **Unit / integration test runner**: Vitest. A shared base config MAY
  live at the workspace root; per-package `vitest.config.ts` files MUST
  extend it rather than diverge.
- **Coverage tool**: `@vitest/coverage-v8`. Each package's
  `vitest.config.ts` MUST configure it with `provider: 'v8'` and the
  90% per-metric thresholds (lines, branches, functions, statements)
  required by Rule VI's Coverage threshold sub-section.
  Reintroducing `@vitest/coverage-istanbul` or any alternative provider
  requires an amendment.
- **Component workshop and visual testing**: Storybook, with stories
  colocated next to their components. The Storybook test addon (or
  equivalent Vitest integration) MUST run stories headlessly in CI to
  cover all five visual-testing modes specified in Rule VI.
- **Storybook viewports and the visual-regression assertion**:
  **`@tms/storybook`** (`src/packages/libs/storybook/`), via its `./viewports` and
  `./visual` subpaths. It is the single source of the predefined viewport
  catalogue every workshop renders at, and of the shared
  `expectVisualMatch`/`expectSnapshotMatch` helpers. Per-package viewport
  lists, Storybook's own `INITIAL_VIEWPORTS`/`MINIMAL_VIEWPORTS`, and
  fresh copies of the screenshot assertion MUST NOT be reintroduced — the
  latter had already been duplicated into three packages before this lib
  existed. See Rule VI's **Viewport coverage** sub-section for how a
  package chooses its set.
- **HTTP mocking for tests**: MSW (`msw`). A shared `handlers/` module
  MAY be exposed from a workspace package (e.g., `@tms/test-fixtures`)
  for reuse across packages.
- **E2E framework**: Playwright. Each app's E2E package
  (`src/tests/e2e/<app>/`) MUST contain its own `playwright.config.ts` honoring the
  `E2E_TARGET` contract.
- **Schema-validated environment variables**: **Zod**, used inside each
  package's `env.ts` to parse `process.env` (Rule VIII). The
  loader for `.env` files MUST be **`dotenv`** (or `dotenvx`) for
  Node/TypeScript runtimes, or the framework-native loader for
  Vite/Next.js apps. Alternative validation libraries (`yup`, `joi`,
  `valibot`, hand-rolled checks) MUST NOT be introduced without an
  amendment. Sharing Zod env schemas across packages via a workspace
  library (e.g., `@tms/env-shared`) is permitted and encouraged when
  the same variables genuinely repeat.
- **Container runtime**: Docker, the default local environment under
  Rule VII. The local stack is composed from a single repo-root
  `docker-compose.yml` that uses `include:` directives to merge
  per-package `docker-compose.yml` files. Every Docker-default package
  under `src/apps/` and `src/services/` MUST publish a `Dockerfile` AND
  a per-package `docker-compose.yml` declaring its service, and the
  root file MUST `include:` it. A package that takes Rule VII's
  non-Docker local environment follows that rule instead. Inline `services:`/`volumes:`/`networks:`
  blocks in the root file are not permitted. The same merged
  compose stack serves as both the local dev environment and the
  local-target E2E surface for Rule VI.
- **Web application framework**: Vite + React, built as a client-rendered
  SPA (no server-rendering meta-framework). Every package under
  `src/apps/` MUST use this pattern unless a documented, package-specific
  need (e.g. SEO, first-paint performance for a public-facing app)
  justifies an amendment introducing a server-rendering framework for
  that package. This keeps every app framework-compatible with
  `src/packages/components/*` packages, which are themselves plain Vite-built
  React with no server/client component boundary to reconcile.
- **Routing**: **React Router in framework mode** (`react-router` +
  `@react-router/dev`'s Vite plugin), configured with `ssr: false` so the
  output stays the client-rendered SPA above, and with file-convention
  routing via `@react-router/fs-routes`. Every package under `src/apps/`
  MUST route this way; the app's `pages/` + `routes/` layout and the rest
  of the contract live in `react-routing`. Alternative routers
  (TanStack Router, wouter), hand-wired `<BrowserRouter>` setups, and
  React Router's declarative/data modes MUST NOT be introduced without an
  amendment.
- **GraphQL server framework**: GraphQL Yoga, with schemas authored
  code-first via Pothos (`@pothos/core`) and input validation via
  `@pothos/plugin-zod` (reusing this repo's mandated Zod investment
  rather than a second validation approach). Apollo Server MUST NOT be
  introduced without an amendment — Yoga runs standalone on the Fetch
  API/Node `http` with no bundled HTTP framework required, and has no
  commercial-platform lock-in.
- **GraphQL client**: TanStack Query (`@tanstack/react-query`) paired
  with `graphql-request` as the transport, for apps/features that need
  to call a GraphQL API. A dedicated GraphQL client with a normalized
  cache (e.g. `urql`) MAY be introduced for a specific package via a
  documented justification (e.g. deeply-nested entity graphs where
  manual cache management becomes a real cost) without requiring a full
  amendment, since it composes alongside rather than replacing this
  default — but MUST NOT become the workspace-wide default without one.
- **JWT signing/verification**: `jose`. `jsonwebtoken` MUST NOT be
  introduced without an amendment — `jose` is Web Crypto-based (runs
  identically across Node/edge/browser), ESM-first, and its explicit
  algorithm-parameter API avoids the "alg confusion" vulnerability class
  `jsonwebtoken`'s more implicit API has historically been prone to.
- **Password hashing**: Argon2id via `@node-rs/argon2` (a prebuilt,
  no-build-toolchain-required native binding, including musl/Alpine
  targets — compatible with this repo's Alpine-based multi-stage
  Docker builds per Rule VII). The plain `argon2` npm package (native
  bindings requiring node-gyp) and `bcrypt`/`bcryptjs` MUST NOT be
  introduced without an amendment.
- **Git hook manager**: Husky, installed at the workspace root with hooks
  checked into `.husky/` and bootstrapped by the `prepare` script (see
  Rule V).
- **Editor configuration**: An `.editorconfig` at the repo root MUST
  define charset (utf-8), end-of-line (lf), final-newline (true), and
  indentation defaults consistent with Biome's configuration.
- **Line endings**: LF only. CRLF MUST NOT enter the repository.
