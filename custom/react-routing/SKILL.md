---
name: react-routing
description: Use when creating or changing a React app under src/apps/: React Router framework mode, routes.ts, pages, and how app source trees are organized and capabilities exposed at routes.
---

# React Routing and App Structure (NON-NEGOTIABLE)

This rule governs how every React application under `src/apps/` is routed
and how its source tree is organized. It sits above `react-mvc-fc.md`: that
rule describes how a *capability* is built (Components → Model → View →
Container → Feature); this one describes how those capabilities are
assembled into an application's **pages** and exposed at **routes**.

## 1. React Router, framework mode

- Every package under `src/apps/` MUST use **React Router in framework
  mode** — `@react-router/dev`'s Vite plugin, a `react-router.config.ts`
  at the package root, a root route module, and a `routes.ts` route
  config. Hand-wiring a router inside application code (declarative
  `<BrowserRouter>`/`<Routes>`, or a bespoke `createBrowserRouter` call)
  is NOT permitted, and alternative routers (TanStack Router, wouter,
  Next.js' router) MUST NOT be introduced without a constitution
  amendment.
- Framework mode MUST be configured with **`ssr: false`** (SPA mode).
  Apps stay client-rendered per `tooling-standards.md`: the build emits a
  static bundle plus a prerendered `index.html`, which is what the
  package's `runtime` container serves. Turning SSR on for a package
  requires the same documented justification (and amendment) that
  introducing any server-rendering framework does.
- `react-router.config.ts` MUST set `appDirectory: "src"` and
  `buildDirectory: "dist"`, so the framework's route modules live under
  the package's `src/` and its output under `dist/`, as
  `naming-and-layout.md` requires of every package.
- Route types MUST come from React Router's typegen: `typecheck` MUST run
  `react-router typegen` before `tsc`, `tsconfig.json` MUST include
  `.react-router/types` (via `include` + `rootDirs`), and the generated
  `.react-router/` directory MUST be gitignored, never committed.

## 2. `src/pages/` — what the app *is*

`src/pages/` holds a **flat list** of page directories — one per page
(`src/pages/sign-in/`, `src/pages/sign-up/`, `src/pages/home/`). Pages
are never nested to mirror a URL hierarchy; the URL hierarchy lives in
`src/routes/`.

- A page directory holds **everything needed to set up and render that
  page**: the page component, its data fetching, and any page-local
  composition. Normally that means importing one or more Features from
  the `web` entry point of one or more feature packages
  (`@tms/feature-<name>/web`), plus Components and the Model.
- A page owns **only the business logic of the thing it is** ("signing
  in", "the signed-in landing surface").
- **Pages MUST be routing-agnostic.** A page MUST NOT import from
  `react-router` — no `useNavigate`, `<Link>`, `redirect`, `useParams`,
  `useSearchParams`, no `loader`/`action`/`meta` exports, no knowledge of
  its own URL. Everything the router knows reaches a page as ordinary
  props: route params and loader data arrive as **simple values**, and
  navigation is raised as an **intent callback** (`onSignUpRequested`,
  `onSaved`) that the route turns into a navigation.
- The page component is suffixed `Page` and its file is kebab-case
  (`sign-in-page.tsx`), per `naming-and-layout.md`; the directory is
  `kebab-case` and SHOULD expose an `index.ts` barrel so routes import
  `../pages/<page>/index.js` rather than reaching inside.
- Pages MUST NOT import from `src/routes/`. The dependency direction is
  fixed: `routes/` → `pages/` → features/components/model.

## 3. `src/routes/` — where the app *is*

`src/routes/` is a **file-convention routing config**, and nothing else.

- `src/routes.ts` MUST derive the route config from the file system with
  `flatRoutes()` from `@react-router/fs-routes`. A hand-maintained route
  table (explicit `route()`/`index()` calls) MUST NOT be used: adding a
  page means adding a file, not editing a list.
- **Every file in `src/routes/` corresponds to exactly one route**, and
  its filename is its URL under React Router's flat-route convention
  (`_index.tsx` → `/`, `sign-in.tsx` → `/sign-in`,
  `posts.$postId.tsx` → `/posts/:postId`). These filenames are
  tool-mandated and are therefore exempt from the kebab-case
  file rule (`naming-and-layout.md`).
- A route module MUST contain **only what the router needs to work**:
  which page renders, route guards/redirects, mapping route params and
  loader/action data onto the page's props, wiring the page's intent
  callbacks to `useNavigate`, and the framework's own exports (`meta`,
  `links`, `loader`/`clientLoader`, `action`/`clientAction`,
  `ErrorBoundary`, `HydrateFallback`).
- A route module MUST NOT contain business logic or presentation beyond
  rendering its page. If a route file grows a form, a data
  transformation, or a layout, that belongs in the page.
- Colocated tests live in `src/routes/__tests/` and MUST be excluded from
  route discovery via `flatRoutes({ ignoredRouteFiles: [...] })` — a test
  file is not a route.

## 4. `src/root.tsx` — the app shell

The root route module holds the document shell (`<html>`, `<Meta>`,
`<Links>`, `<Scripts>`) and **app-wide providers only** (store provider,
feature providers, theme). It MUST NOT render user-facing surfaces of its
own; anything a user sees belongs to a page.

## 5. Testing the split

The three tiers of `testing-discipline.md` map onto this structure as
follows, and packages MUST cover all three:

- **Pages** are tested like any other component: render them with the
  props/callbacks a route would supply, assert what they render and that
  they raise the right intents. Because pages never touch the router,
  these tests need no router context.
- **Route modules** are tested through React Router's
  `createRoutesStub()`: assert which page a URL renders, that guards
  redirect where they should, and that a page's intent callback lands on
  the right URL.
- **URL-level behavior** (deep links, redirects, client-side navigation,
  reload persistence) is asserted in the app's `<app>-e2e` Playwright
  package, against the real build.

## Rationale

Framework mode gives every app the same routing model, the same build,
and generated route types — instead of a hand-rolled router per app that
drifts. Splitting `pages/` from `routes/` puts a hard seam between *what
a screen does* and *where it lives*: pages stay pure compositions of
features that can be rendered, tested, and re-pointed at a different URL
without touching them, while routes stay small enough to read as a
sitemap. The flat page list plus file-convention routes means adding a
screen is always the same two-step move — one directory, one route file —
and answering "what does this app contain?" is `ls src/pages/`, while
"what URLs does it serve?" is `ls src/routes/`.
