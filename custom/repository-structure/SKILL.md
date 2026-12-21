---
name: repository-structure
description: Use when creating a package or deciding where code belongs under src/ (apps, services, repositories, infra, src/tests/ e2e and stress suites, or src/packages/ styles, components, features, libs), when organizing a feature package's web/server/shared code, or when editing pnpm-workspace.yaml or cross-category dependencies.
---

# Repository Structure

All source code in this monorepo lives under `src/`. Code is split by one
question first: **could this, even in theory, be packaged and published to
npm?**

- **Yes** → it is a *package* and lives under `src/packages/`.
- **No** — it is deployed (an app or a service), it owns a database, it
  is infrastructure, or it is a large standalone test suite → it lives
  directly under `src/`.

```
src/
  apps/            deployables (frontends)
  services/        deployables (backends)
  repositories/    database-owning code
  infra/           shared infrastructure code
  tests/           large, independent test packages
    e2e/
    stress/
  packages/        anything publishable to npm
    styles/
    components/
    features/
    libs/
```

The first level under `src/` is restricted to `apps`, `services`,
`repositories`, `infra`, `tests`, and `packages`; the first level under
`src/tests/` is restricted to `e2e` and `stress`; the first level under
`src/packages/` is restricted to `styles`, `components`, `features`, and
`libs`. Adding a category at any of these levels requires a constitution
amendment.

| Category | Path | Contains |
|----------|------|----------|
| Apps | `src/apps/` | Deployable frontends — anything an end user sees (websites, web apps, admin UIs). |
| Services | `src/services/` | Deployable backends — anything that exposes a reachable API, internal or external. |
| Repositories | `src/repositories/` | All database-touching code: schemas, migrations, query layers, ORMs. |
| Infra | `src/infra/` | Reusable infrastructure code (Terraform modules, CDK constructs, shared cloud configuration) consumed by apps and services. No application logic. |
| E2E tests | `src/tests/e2e/` | One package per tested app or service, driving its deployed build (Playwright for apps, supertest for services). |
| Stress tests | `src/tests/stress/` | One package per tested service, load-testing its deployed build with Artillery. |
| Styles | `src/packages/styles/` | Shared frontend styling tooling and configuration (e.g., Tailwind config, design tokens, shared PostCSS/CSS setup) consumed by component libraries, features, and apps. No component markup or application logic. |
| Components | `src/packages/components/` | Reusable UI components (presentational building blocks). |
| Features | `src/packages/features/` | Pre-built, reusable end-to-end feature slices — one package per feature, holding that feature's frontend, backend logic, and the code they share (see *Feature packages*). |
| Libraries | `src/packages/libs/` | Shared, framework-agnostic TypeScript code with no UI and no DB I/O. |

**Package location rule**: Every workspace package MUST live exactly one
level deep inside its category:

- `src/<category>/<name>/` for `apps`, `services`, `repositories`, `infra`;
- `src/tests/<kind>/<target>/` for `e2e` and `stress`, where `<target>`
  is the name of the app or service under test;
- `src/packages/<category>/<name>/` for `styles`, `components`,
  `features`, `libs`.

Packages MUST NOT live directly under `src/`, `src/tests/`,
`src/packages/`, or a category directory's parent, and MUST NOT nest further without an
amendment justifying the exception. There are no category-level packages:
every feature is its own package (`src/packages/features/auth/`), not a
subpath of one shared features package.

**Publishable by construction**: everything under `src/packages/` MUST be
buildable as a standalone npm package even if it is never published — a
`package.json` with explicit `exports`, a `build` that emits to `dist/`,
no imports of `src/apps/`, `src/services/`, or another package's
internals (only its public `exports`), and no runtime dependence on the
monorepo's directory layout. A package MAY depend on `repositories` only
from a server-only entry point (see *Feature packages*).

**Cross-category dependency direction** (recommended, not yet
mandatory): `apps` → `features` → (`components`, `repositories`) →
`libs`; `services` → (`features` server entry points, `repositories`,
`libs`). `components`, `features`, and `apps` MAY also depend on
`styles`. `libs` and `styles` MUST NOT import from any other category.
Nothing under `src/packages/` may import from `apps` or `services`.
Cycles between categories MUST be avoided; reviewers SHOULD flag them.

**Workspace glob**: The `pnpm-workspace.yaml` MUST list each category
explicitly:

```yaml
packages:
  - "src/apps/*"
  - "src/services/*"
  - "src/repositories/*"
  - "src/infra/*"
  - "src/tests/*/*"
  - "src/packages/*/*"
```

## Feature packages

A feature package holds everything one capability needs on every runtime,
so frontend and backend can share code (validation rules, constants,
types, error codes, the API contract) instead of duplicating it. Its
source is split **by runtime**, because that is the boundary a bundler
and the type checker care about:

```
src/packages/features/<name>/        @tms/feature-<name>
  package.json                       exports: ./web  ./web/mocks  ./server  ./shared
  tsconfig.json                      references the three below
  tsconfig.shared.json               lib ES2022, types: []        (no DOM, no Node)
  tsconfig.web.json                  DOM + vite types, Bundler     (web + shared)
  tsconfig.server.json               node types, NodeNext          (server + shared)
  schema.graphql                     API contract emitted from server/, read by web codegen
  src/
    shared/    runtime-agnostic: zod schemas, constants, types, error codes
    server/    Node: API schema/resolvers, domain logic, repository calls
    web/       React, organized per react-mvc-fc / rtk-query:
               model/ views/ containers/ api/ hooks/ mocks/ __stories/
```

- **Import direction**: `web → shared` and `server → shared` only.
  `shared` imports neither; `web` and `server` never import each other.
  This is enforced three ways: the per-runtime `tsconfig`s (shared code
  that touches `window` or `fs` fails typecheck because those types are
  absent; `server/` is not in the web program and vice versa), Biome
  `noRestrictedImports` overrides per folder, and the package `exports`.
- **Entry points, no root barrel**: consumers import a runtime subpath —
  apps import `@tms/feature-<name>/web`, services import
  `@tms/feature-<name>/server`. A feature MUST NOT expose a root `"."`
  export or any barrel that re-exports more than one runtime; that is how
  server code leaks into a browser bundle.
- **Dependencies**: libraries both sides use at runtime (`zod`, `graphql`)
  are `dependencies`. Libraries only one side uses (React and UI packages
  for `web`; crypto, database, server frameworks for `server`) are
  **optional `peerDependencies`**, supplied by the consuming app or
  service, so installing a feature for one runtime never drags in the
  other's dependencies.
- **No deployables in features**: a feature's `server/` is a library, not
  a server. It exports what a service composes (e.g.
  `registerAuth(builder, deps)`, a GraphQL subschema, handlers). The
  HTTP server, health endpoint, `Dockerfile`, and compose file stay in
  the service under `src/services/` (Rule VII).
- **Configuration is injected**: feature code MUST NOT read
  `process.env`. The service (or app) owns `env.ts` per Rule VIII and
  passes config and clients into the feature's server entry point.
- **Shared code uses `.js` import extensions** on relative imports so it
  compiles under both `NodeNext` and `Bundler` resolution.
- **Tests run per runtime**: separate Vitest projects — Node environment
  for `server/` and `shared/`, the browser/Storybook setup for `web/`.
  Coverage thresholds (Rule VI) apply to the package as a whole.
- A feature with no backend simply has no `server/` (and no `./server`
  export); one with no UI has no `web/`. `shared/` exists whenever both
  sides exist.
- Features MAY depend on other features through their public subpaths
  (e.g. `feature-auth/web` using `feature-forms/web`), never through
  internals.

## App-internal structure

Inside a package under `src/apps/`, the `src/` tree is organized as
`pages/` (one directory per screen, flat) + `routes/` (one file per URL,
React Router file convention) + `root.tsx`, per `react-routing.md`. React
code in packages follows `react-mvc-fc.md` instead.

## Test packages

Large test suites that run against a deployed build, rather than against
source, are independent packages under `src/tests/`, grouped by kind:

```
src/tests/
  e2e/
    web/          @tms/web-e2e        (Playwright, targets src/apps/web)
    auth-api/     @tms/auth-api-e2e   (supertest, targets src/services/auth-api)
  stress/
    auth-api/     @tms/auth-api-stress (Artillery, targets src/services/auth-api)
```

- The folder is named for the **target** (the app or service under
  test); the package is named `@tms/<target>-<kind>`.
- One package per target per kind. E2E and stress suites for the same
  service are separate packages.
- Test packages depend on their target only through its deployed surface
  (a URL from `E2E_TARGET`), never by importing its source. They MAY
  import shared fixtures and test helpers from `src/packages/libs/`.
- Fast tests (unit, integration, Storybook) are NOT test packages: they
  stay colocated with the code they cover, per `naming-and-layout`.
- See `testing-discipline` for what each kind must cover and how it runs.

## Boundary heuristics

Resolve "where does this go?" questions:

- An HTTP/RPC server or worker that gets deployed? → `src/services/`.
- A user-facing app shell that gets deployed? → `src/apps/`.
- An end-to-end or stress suite that drives a deployed app or service? →
  `src/tests/e2e/<target>/` or `src/tests/stress/<target>/`. Unit and
  integration tests stay next to their code.
- Touches the database directly (raw SQL, Prisma client, Mongo driver,
  etc.)? → `src/repositories/`.
- A reusable Terraform module, CDK construct, or shared cloud
  configuration consumed by multiple apps or services? → `src/infra/`.
  Package-specific Terraform roots (used by exactly one app or service)
  belong in that package's own `infra/` subdirectory, NOT here.
- A drop-in capability that wires UI + data + actions together (e.g.,
  "user onboarding flow", "billing portal"), including the backend logic
  behind it? → `src/packages/features/<name>/`. Its UI goes in `web/`,
  its resolvers/domain logic in `server/`, code both need in `shared/`.
- A reusable button, form control, modal, or layout primitive? →
  `src/packages/components/`.
- Pure logic, no UI, no DB, no HTTP server, not specific to one feature?
  → `src/packages/libs/`. Logic specific to one feature goes in that
  feature's `shared/` instead.
- Frontend styling tooling or configuration (a Tailwind config, a design
  token set, a shared PostCSS setup) meant to be consumed by multiple
  component libraries, features, or apps? → `src/packages/styles/`.
  Package-specific styling that only one app or component uses stays
  inside that package, NOT here.
- Unsure whether something is a package? Ask whether it could be
  published to npm and installed elsewhere without this repo. If yes, it
  belongs under `src/packages/`.
