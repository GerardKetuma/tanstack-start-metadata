---
name: tanstack-start-metadata
description: Generate favicons, web app manifest, and SEO metadata (Open Graph, Twitter Cards, theme color, canonical) for a TanStack Start project — and wire everything into the root route's `head()` function plus a reusable `seo()` helper. Use whenever the user mentions favicons, app icons, PWA / `site.webmanifest`, SEO setup, social share previews, OG tags, Twitter cards, or wants to make their TanStack Start app look polished when linked. Trigger even if the user only asks for one slice (just favicons, just OG tags, just a manifest) — the skill handles partial workflows and leaves untouched routes alone. Also trigger on phrasings like "set up metadata", "make my app shareable", "add app icons", or any request that ends in changes to `__root.tsx` head config or `public/` icon files. Do NOT trigger for non-TanStack-Start projects (Next.js, Remix, Vite-only) — those have their own conventions.
---

# TanStack Start Metadata

This skill generates a complete metadata kit (favicons, web app manifest, SEO meta tags) for a TanStack Start project and wires it into the framework's `head()` API on the root route. It's designed for any TanStack Start project — single-app or monorepo, SSR or SPA mode.

## Why this exists

TanStack Start manages the document head declaratively via the `head` option on routes. Unlike Next.js (which has `metadata` exports) or Rails (which uses ERB layouts), the source of truth for `<title>`, `<meta>`, `<link>`, and `<script>` lives in the `head()` function returned from `createRootRoute()` (site-wide tags) and `createFileRoute()` (per-page overrides). Static assets live in `public/` and are served from `/`.

That means a complete metadata setup needs three coordinated changes:

1. **Static files** in `public/`: favicon set, manifest, optional OG image.
2. **A `seo()` helper** in `src/utils/seo.ts` that returns an array of meta entries for `title` + `description` + `og:*` + `twitter:*`. Call it from any route's `head()` to avoid duplicating the OG/Twitter boilerplate.
3. **Root route updates** in `src/routes/__root.tsx` (or `app/routes/__root.tsx`): favicon `<link>` entries and a `seo()` call for site-wide defaults.

This skill does all three in one pass, idempotently, without clobbering existing route logic (loaders, `beforeLoad`, hreflang spreads, etc.).

## Prerequisites

ImageMagick v7+ is required for image conversion. Verify:

```bash
which magick
```

If not found, instruct the user to install:

- **macOS**: `brew install imagemagick`
- **Linux (Debian/Ubuntu)**: `sudo apt install imagemagick`
- **Windows**: download from imagemagick.org

Stop if it isn't installed — the rest of the workflow depends on it.

## Step 1 — Locate the TanStack Start app

The skill must operate on the directory containing `vite.config.*`, `src/routes/__root.tsx` (or `app/routes/__root.tsx`), and `public/`. Detection order:

1. **Walk up from cwd** looking for `vite.config.{ts,js,mts,mjs}` whose contents reference `tanstackStart` (`@tanstack/react-start/plugin/vite` or `@tanstack/solid-start/plugin/vite`). That marks the app root.
2. **Monorepo fallback**: if cwd is a workspace root (has `pnpm-workspace.yaml`, `turbo.json`, or `package.json` with `workspaces`), look for `apps/*/vite.config.*` matching the same marker. If multiple matches, ask the user which app to target — never guess.
3. **Routes directory**: under the app root, find the routes directory by reading `tsr.config.json` if it exists (the `routesDirectory` field), otherwise default to `src/routes` and fall back to `app/routes` if `src/routes` is absent. The root file is `__root.tsx` inside that directory.
4. **Public directory**: `public/` at the app root (Vite default). If the app uses a custom `publicDir` in `vite.config.*`, honor that.

If you can't confidently find any of these, ask before writing files. Do not put assets in the wrong place.

Report what you found before continuing: app root, routes directory, root file path, public directory.

## Step 2 — Validate the source image

Confirm the source image path the user provided:

1. File exists.
2. Extension is one of `.png`, `.jpg`, `.jpeg`, `.svg`, `.webp`, `.gif`.
3. For PNG/JPG sources, ideally ≥ 512×512 (so the 512px PWA icon isn't upscaled). Warn if smaller; don't block.

Note whether it's an SVG — if so, you'll also copy it as `favicon.svg` (browsers prefer it for sharp rendering at any DPI).

## Step 3 — Gather metadata defaults

Resolve these fields. Pull from existing sources first, then ask the user for what's missing. Do **not** silently invent values for any field that ends up in user-visible HTML.

| Field           | Source priority                                                                            | Required?                            |
| --------------- | ------------------------------------------------------------------------------------------ | ------------------------------------ |
| `name`          | existing `site.webmanifest`.name → `package.json`.name (titlecased) → ask                  | yes                                  |
| `shortName`     | existing manifest.short_name → derived from `name` (≤12 chars) → ask if ambiguous          | yes                                  |
| `title`         | existing `<title>` in current `head()` → `name` → ask                                      | yes                                  |
| `description`   | `package.json`.description → ask                                                           | yes                                  |
| `themeColor`    | existing manifest.theme_color → ask (default `#ffffff`)                                    | yes                                  |
| `bgColor`       | existing manifest.background_color → ask (default `#ffffff`)                               | yes                                  |
| `siteUrl`       | ask (e.g. `https://myapp.com`) — needed for canonical + absolute OG image                  | yes if any OG/canonical is requested |
| `ogImage`       | ask (path under `public/` like `/og.png`, or an absolute URL)                              | optional                             |
| `twitterHandle` | ask (without `@`)                                                                          | optional                             |

If `package.json` name is `@scope/foo-bar`, strip the scope and titlecase to `Foo Bar` for the default. Always confirm with the user before committing — guesses here become user-visible mistakes.

## Step 4 — Generate favicon files

Use the bundled `scripts/generate-favicons.sh` helper. It encapsulates the ImageMagick incantations (with `-background none` placed BEFORE the input so SVG transparency is preserved) and writes a consistent set:

```bash
bash <skill-dir>/scripts/generate-favicons.sh <source-image> <public-dir>
```

This produces, in `<public-dir>`:

- `favicon.ico` (multi-resolution: 16×16, 32×32, 48×48)
- `favicon-16x16.png`
- `favicon-32x32.png`
- `favicon-96x96.png`
- `apple-touch-icon.png` (180×180)
- `web-app-manifest-192x192.png`
- `web-app-manifest-512x512.png`
- `favicon.svg` (only if source is SVG — the script copies it through)

If any file already exists, the script overwrites it. Surface that fact in the summary so the user isn't surprised.

If you prefer to issue the `magick` commands inline (e.g., the script can't be executed in the current sandbox), the canonical recipes are documented in [scripts/generate-favicons.sh](scripts/generate-favicons.sh) — open it and replicate the commands one at a time, substituting the public directory.

## Step 5 — Write `site.webmanifest`

Place it at `<public-dir>/site.webmanifest`. The file is small but the field choices matter — Chrome/Edge use it for installability and Android home-screen icons.

Template lives at [assets/site.webmanifest](assets/site.webmanifest). Substitute `{{NAME}}`, `{{SHORT_NAME}}`, `{{THEME_COLOR}}`, `{{BACKGROUND_COLOR}}` from Step 3.

If a manifest already exists:

- **Preserve** any fields the user customized that aren't in the template (`scope`, `start_url`, `categories`, `screenshots`, `shortcuts`, etc.).
- **Replace** the `icons` array (your generated PNGs are now the source of truth).
- **Update** `name`, `short_name`, `theme_color`, `background_color` to match Step 3 — but only after confirming the user wants these overwritten if they differ from existing values.

Keep `purpose: "maskable"` on the 192/512 icons — that's what makes them render correctly inside Android's adaptive icon mask. If the source image has tight padding (e.g. a logo edge-to-edge), warn the user that maskable icons need a "safe zone" (centered ~80% of the canvas) and suggest re-exporting with padding before regenerating.

## Step 6 — Create or update the `seo()` helper

Path: `<app-root>/src/utils/seo.ts` (or `app/utils/seo.ts` matching the routes directory convention).

If the file does **not** exist, copy [assets/seo.ts](assets/seo.ts). It exports a `seo()` function returning an array of meta entries — `title`, `description`, OG, Twitter — that can be spread into any route's `head().meta`. Calling it keeps every page consistent and lets per-page routes override just `title` + `description` while inheriting everything else.

If the file **already exists**, do not overwrite. Read it, see what fields it accepts, and use whatever signature is already there in Step 7. Mention to the user that you reused the existing helper.

## Step 7 — Update the root route

Path: `<routes-dir>/__root.tsx`. This is where site-wide tags live. The TanStack Start `head()` function returns `{ meta, links, scripts?, styles? }` and is called for every route match — child routes can override `title` and `meta` with the same `name`/`property` (last match wins).

Key edit principles:

1. **Preserve everything else.** `beforeLoad`, `loader`, `component`, context typing, existing imports, and any non-favicon link/meta entries (hreflang, custom CSS, fonts) must stay untouched.
2. **Add the import** for the `seo()` helper if not already present: `import { seo } from '@/utils/seo'` (use the alias the project uses; check `tsconfig.json` paths or fall back to a relative import).
3. **Replace the favicon-related `links`** — remove any `rel="icon"`, `rel="shortcut icon"`, `rel="apple-touch-icon"`, or `rel="manifest"` entries, then add the canonical block (see below).
4. **Spread `seo({...})`** into `meta` for site-wide defaults. If a `title` meta entry already exists in the array, replace it; the helper sets it.
5. **Keep `charSet` and `viewport`** at the top of the meta array — they're often hand-tuned (e.g., `maximum-scale=1.0` for iOS).

The canonical favicon `links` block:

```ts
{ rel: 'icon', type: 'image/svg+xml', href: '/favicon.svg' },        // OMIT if source isn't SVG
{ rel: 'icon', type: 'image/png', sizes: '32x32', href: '/favicon-32x32.png' },
{ rel: 'icon', type: 'image/png', sizes: '16x16', href: '/favicon-16x16.png' },
{ rel: 'icon', href: '/favicon.ico' },
{ rel: 'apple-touch-icon', sizes: '180x180', href: '/apple-touch-icon.png' },
{ rel: 'manifest', href: '/site.webmanifest' },
```

The site-wide `seo()` call inside `head()`:

```ts
...seo({
  title: '{{TITLE}}',
  description: '{{DESCRIPTION}}',
  image: '{{OG_IMAGE_ABSOLUTE_URL_OR_OMIT}}',
  url: '{{SITE_URL_OR_OMIT}}',
  twitterHandle: '{{TWITTER_OR_OMIT}}',
}),
```

For full before/after examples covering common project shapes (clean root, root with hreflang, root with i18n context, SPA mode), see [references/examples.md](references/examples.md).

## Step 8 — Optional: theme-color meta + canonical

If the user provided a `themeColor`, also add a `theme-color` meta entry to the root `head().meta`:

```ts
{ name: 'theme-color', content: '{{THEME_COLOR}}' },
```

This controls the browser chrome color on Chrome Android and Safari iOS. The same value is in the manifest, but the meta tag is what mobile browsers actually read for the address bar.

If the user provided a `siteUrl`, also encourage adding a per-page `canonical` link in `head().links` for routes whose canonical URL is computable from the route match. Don't force it on the root — root canonicals get overridden by every child route anyway. Document the pattern in your summary so the user can adopt it later.

## Step 9 — Summary

Report back to the user, concisely:

- App root that was targeted (and which app, in a monorepo).
- Files generated (full list with paths) and which existed before (overwritten).
- New imports added to `__root.tsx`.
- The fields that were used and where they came from (e.g. "name from package.json", "description from your input").
- Anything skipped or warnings raised (small source image, manifest fields preserved, etc.).
- Reminder to re-run `pnpm dev` (or `npm run dev`) — Vite sometimes caches `/public` aggressively; a hard refresh of the browser is also worth mentioning.

## Error handling

- **No TanStack Start project found**: stop and ask. Do not generate files into a non-Start project — the `head()` API is what makes the metadata work.
- **Multiple Start apps in a monorepo**: ask which one. Never guess.
- **`__root.tsx` AST is unusual** (e.g., dynamic head function, no static `head` key): make the edits you can (assets + manifest + seo.ts), then print the exact snippet the user should paste into their `head()` and stop short of editing the file.
- **ImageMagick fails** on the input: surface the exact stderr. Most failures are due to a corrupted source or a missing delegate (e.g., no SVG support — install `librsvg`).

## When NOT to use this skill

- Plain Vite + React (no `tanstackStart()` plugin) — the `head()` API doesn't exist there. Use a different favicon skill or manual `<link>` tags in `index.html`.
- Next.js, Remix, Astro — they have their own metadata APIs. Wrong tool.
- TanStack Router without Start in pure SPA mode where `<HeadContent />` isn't rendered — the head config will silently do nothing. If you find this case, surface it: tell the user they need to render `<HeadContent />` in their root component before this work has any effect.

## Reference files

- [scripts/generate-favicons.sh](scripts/generate-favicons.sh) — ImageMagick recipes bundled as one shell script.
- [assets/seo.ts](assets/seo.ts) — drop-in `seo()` helper template.
- [assets/site.webmanifest](assets/site.webmanifest) — manifest template with `{{...}}` placeholders.
- [references/head-api.md](references/head-api.md) — TanStack Start `head()` API surface (meta/link/script entry shapes, dedup rules, per-route override behavior).
- [references/examples.md](references/examples.md) — full before/after `__root.tsx` rewrites for several common project shapes.
