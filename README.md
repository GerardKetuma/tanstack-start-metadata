# tanstack-start-metadata

> Generate favicons, web app manifest, and SEO metadata for a [TanStack Start](https://tanstack.com/start) project — and wire everything into the root route's `head()` function plus a reusable `seo()` helper.

A drop-in [agent skill](https://github.com/vercel-labs/skills) for Claude Code, Cursor, Codex, and any other agent that supports the open Skills format. Point it at a logo image and it will:

- Generate the full favicon set (`favicon.ico` multi-res, PNG sizes, `apple-touch-icon`, PWA 192/512 maskable icons, and `favicon.svg` if your source is an SVG)
- Write a `site.webmanifest` with sensible PWA defaults
- Create or reuse a `src/utils/seo.ts` helper that emits `<title>`, `<meta name="description">`, Open Graph, and Twitter Card tags
- Patch your `src/routes/__root.tsx` (or `app/routes/__root.tsx`) to register the favicon `<link>` block and call `seo({ ... })` for site-wide defaults — without touching your loaders, `beforeLoad`, hreflang spreads, or other route logic
- Detect monorepo layouts (`apps/*/vite.config.*`) and ask which app to target if there are multiple TanStack Start apps

The skill is TanStack Start–aware: it edits the framework's `head()` API rather than dumping `<link>` tags into `index.html` (which doesn't even exist in a Start project). It honors `tsr.config.json`'s `routesDirectory` setting and a custom Vite `publicDir` if you have one.

## Install

```bash
npx skills add GerardKetuma/tanstack-start-metadata
```

This places the skill under your agent's skills directory (e.g. `~/.claude/skills/tanstack-start-metadata/` for Claude Code). The `npx skills` CLI ([vercel-labs/skills](https://github.com/vercel-labs/skills)) handles the install across multiple agents.

To install for a specific agent only:

```bash
npx skills add GerardKetuma/tanstack-start-metadata --agent claude-code
# or: --agent cursor, --agent codex, etc.
```

To install at the project level instead of globally:

```bash
cd your-tanstack-start-project
npx skills add GerardKetuma/tanstack-start-metadata --scope project
```

## Prerequisites

[ImageMagick v7+](https://imagemagick.org/) is required for image conversion. The skill checks for the `magick` binary before doing any work.

| OS                      | Install                              |
| ----------------------- | ------------------------------------ |
| macOS                   | `brew install imagemagick`           |
| Linux (Debian / Ubuntu) | `sudo apt install imagemagick`       |
| Windows                 | <https://imagemagick.org/script/download.php> |

If your source image is an SVG, you may also want `librsvg` so ImageMagick can rasterize it (`brew install librsvg` / `apt install librsvg2-bin`).

## Use

Once installed, just ask your agent in plain language. The skill triggers on phrasings like:

- "Generate favicons from `./logo.svg` for my app"
- "Set up SEO and OG tags for my TanStack Start project"
- "Add a web manifest and app icons"
- "Make my app shareable on Twitter and LinkedIn"

The agent will:

1. Locate your TanStack Start app (handles monorepos — asks if ambiguous)
2. Validate your source image
3. Resolve metadata defaults from `package.json` and any existing `site.webmanifest`, then ask you for what's missing (title, description, theme color, OG image URL, Twitter handle, etc.)
4. Run the bundled favicon generator
5. Write or update `public/site.webmanifest`, preserving any custom fields you'd already added
6. Drop in `src/utils/seo.ts` if you don't already have one
7. Patch `src/routes/__root.tsx` to register the favicon links and spread `seo({ ... })` into `head().meta` — leaving your loaders, context, and any existing link entries (hreflang, custom CSS) untouched

## What it generates

| File                                        | Purpose                                                                 |
| ------------------------------------------- | ----------------------------------------------------------------------- |
| `public/favicon.ico`                        | Multi-resolution ICO (16/32/48) — what legacy browsers and Windows pin tiles request |
| `public/favicon-16x16.png`                  | Small browser tab icon                                                  |
| `public/favicon-32x32.png`                  | Standard browser tab icon                                               |
| `public/favicon-96x96.png`                  | Larger browser/Android contexts                                         |
| `public/apple-touch-icon.png` (180×180)     | iOS home-screen icon                                                    |
| `public/web-app-manifest-192x192.png`       | Android home-screen icon (maskable)                                     |
| `public/web-app-manifest-512x512.png`       | Splash screen / large maskable icon                                     |
| `public/favicon.svg`                        | Sharp-at-any-DPI icon (only when source is SVG)                         |
| `public/site.webmanifest`                   | PWA manifest with theme/background color, name, icons                   |
| `src/utils/seo.ts`                          | Reusable `seo({ title, description, image, url, twitterHandle })` helper |

And in your `__root.tsx`, the `head()` function gains:

```ts
meta: [
  { charSet: 'utf-8' },
  { name: 'viewport', content: 'width=device-width, initial-scale=1' },
  { name: 'theme-color', content: '#ffffff' },
  ...seo({
    title: 'My App',
    description: 'One-line summary that shows up in Google and link previews.',
    image: 'https://myapp.com/og.png',
    url: 'https://myapp.com',
    twitterHandle: 'myapp',
  }),
],
links: [
  { rel: 'icon', type: 'image/svg+xml', href: '/favicon.svg' }, // SVG sources only
  { rel: 'icon', type: 'image/png', sizes: '32x32', href: '/favicon-32x32.png' },
  { rel: 'icon', type: 'image/png', sizes: '16x16', href: '/favicon-16x16.png' },
  { rel: 'icon', href: '/favicon.ico' },
  { rel: 'apple-touch-icon', sizes: '180x180', href: '/apple-touch-icon.png' },
  { rel: 'manifest', href: '/site.webmanifest' },
],
```

## Per-page overrides

After the root is set up, override metadata on individual pages using the same `seo()` helper. TanStack Router automatically dedupes `title` and `meta` entries by `name`/`property` — the deepest match wins:

```tsx
// src/routes/posts.$postId.tsx
import { createFileRoute } from '@tanstack/react-router'
import { seo } from '@/utils/seo'

export const Route = createFileRoute('/posts/$postId')({
  loader: async ({ params }) => fetchPost(params.postId),
  head: ({ loaderData }) => ({
    meta: seo({
      title: `${loaderData.title} | My App`,
      description: loaderData.excerpt,
      image: loaderData.coverImage, // overrides the default OG image
    }),
    links: [
      { rel: 'canonical', href: `https://myapp.com/posts/${loaderData.slug}` },
    ],
  }),
  component: PostPage,
})
```

Favicon `<link>` entries don't dedupe, so they only need to live at root.

## When NOT to use this skill

- **Plain Vite + React** (no `tanstackStart()` plugin) — the `head()` API doesn't exist there. Use a different favicon tool or hand-write `<link>` tags into `index.html`.
- **Next.js, Remix, Astro** — they have their own metadata APIs (`metadata` exports, `meta` route exports, `<head>` slots respectively). Wrong tool.
- **TanStack Router in pure SPA mode without `<HeadContent />` rendered** — head config will silently do nothing. Render `<HeadContent />` somewhere first.

## Skill layout

```
tanstack-start-metadata/
├── SKILL.md                       # Skill entry point with the workflow
├── scripts/
│   └── generate-favicons.sh       # ImageMagick wrapper (one shot)
├── assets/
│   ├── seo.ts                     # Drop-in helper template
│   └── site.webmanifest           # Manifest template with {{...}} placeholders
├── references/
│   ├── head-api.md                # TanStack head() API reference
│   └── examples.md                # Before/after __root.tsx rewrites
├── README.md
└── LICENSE
```

## Manual install (no `npx skills`)

If you'd rather not use the skills CLI, clone this repo into your agent's skills directory:

**Claude Code (global)**

```bash
git clone https://github.com/GerardKetuma/tanstack-start-metadata \
  ~/.claude/skills/tanstack-start-metadata
```

**Claude Code (project)**

```bash
cd your-project
git clone https://github.com/GerardKetuma/tanstack-start-metadata \
  .claude/skills/tanstack-start-metadata
```

The skill's `name` and `description` are read from the YAML frontmatter at the top of `SKILL.md`, so this is all that's required for the agent to discover it.

## Contributing

Issues and PRs welcome. The skill is intentionally small in surface — favicons + manifest + SEO meta + root route wiring. If you have a related but distinct workflow in mind (e.g. social card generators, sitemap generation, structured data / JSON-LD), open an issue first to discuss whether it belongs here or as a sibling skill.

## License

MIT — see [LICENSE](LICENSE).
