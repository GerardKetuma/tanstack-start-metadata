# `__root.tsx` rewrite examples

Concrete before/after diffs for common project shapes. The goal is the same in each case: add the favicon `<link>` block, add the `seo()` import + spread, and leave everything else (loaders, context, hreflang, custom CSS) untouched.

The `seo()` helper signature these examples use:

```ts
seo({ title, description?, image?, url?, twitterHandle?, keywords? })
```

---

## Example 1 — Clean root from `create-tanstack` (the boilerplate)

### Before

```tsx
// src/routes/__root.tsx
import { createRootRoute, HeadContent, Outlet, Scripts } from '@tanstack/react-router'

export const Route = createRootRoute({
  head: () => ({
    meta: [
      { charSet: 'utf-8' },
      { name: 'viewport', content: 'width=device-width, initial-scale=1' },
      { title: 'My App' },
    ],
  }),
  component: RootComponent,
})

function RootComponent() {
  return (
    <html>
      <head>
        <HeadContent />
      </head>
      <body>
        <Outlet />
        <Scripts />
      </body>
    </html>
  )
}
```

### After

```tsx
// src/routes/__root.tsx
import { createRootRoute, HeadContent, Outlet, Scripts } from '@tanstack/react-router'
import { seo } from '@/utils/seo'

export const Route = createRootRoute({
  head: () => ({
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
      { rel: 'icon', type: 'image/png', sizes: '32x32', href: '/favicon-32x32.png' },
      { rel: 'icon', type: 'image/png', sizes: '16x16', href: '/favicon-16x16.png' },
      { rel: 'icon', href: '/favicon.ico' },
      { rel: 'apple-touch-icon', sizes: '180x180', href: '/apple-touch-icon.png' },
      { rel: 'manifest', href: '/site.webmanifest' },
    ],
  }),
  component: RootComponent,
})

function RootComponent() {
  return (
    <html>
      <head>
        <HeadContent />
      </head>
      <body>
        <Outlet />
        <Scripts />
      </body>
    </html>
  )
}
```

---

## Example 2 — SVG source

If the source image is an SVG, the favicon script also writes `favicon.svg`. Add the SVG entry **first** in the `links` array — browsers walk the icon list in order and prefer the first one they understand:

```ts
links: [
  { rel: 'icon', type: 'image/svg+xml', href: '/favicon.svg' },  // ← added
  { rel: 'icon', type: 'image/png', sizes: '32x32', href: '/favicon-32x32.png' },
  { rel: 'icon', type: 'image/png', sizes: '16x16', href: '/favicon-16x16.png' },
  { rel: 'icon', href: '/favicon.ico' },
  { rel: 'apple-touch-icon', sizes: '180x180', href: '/apple-touch-icon.png' },
  { rel: 'manifest', href: '/site.webmanifest' },
],
```

---

## Example 3 — Root with i18n and existing hreflang

### Before

```tsx
// src/routes/__root.tsx
import type { QueryClient } from '@tanstack/react-query'
import { createRootRouteWithContext } from '@tanstack/react-router'
import { authQueryOptions } from '@/auth/queries'
import { RootComponent } from '@/components/root-component'
import { getLocale } from '@/paraglide/runtime'
import appCss from '@/styles.css?url'
import { buildHreflangLinks } from '@/utils/hreflang'

export interface RouterAppContext { queryClient: QueryClient }

export const Route = createRootRouteWithContext<RouterAppContext>()({
  beforeLoad: ({ context }) => {
    context.queryClient.prefetchQuery(authQueryOptions())
    if (typeof document !== 'undefined') {
      document.documentElement.setAttribute('lang', getLocale())
    }
  },
  head: ({ match }) => {
    const hreflangs = buildHreflangLinks(match.pathname ?? '/')
    return {
      meta: [
        { charSet: 'utf-8' },
        { name: 'viewport', content: 'width=device-width, initial-scale=1' },
        { title: 'My App' },
      ],
      links: [
        { rel: 'stylesheet', href: appCss },
        ...hreflangs.map(h => ({
          rel: h.rel,
          ...(h.hrefLang ? { hrefLang: h.hrefLang } : {}),
          href: h.href,
        })),
      ],
    }
  },
  component: RootComponent,
})
```

### After

Note how the `seo()` spread, the `theme-color` meta, and the favicon links are added — but the existing `beforeLoad`, the hreflang spread, and the `appCss` stylesheet are all preserved untouched.

```tsx
// src/routes/__root.tsx
import type { QueryClient } from '@tanstack/react-query'
import { createRootRouteWithContext } from '@tanstack/react-router'
import { authQueryOptions } from '@/auth/queries'
import { RootComponent } from '@/components/root-component'
import { getLocale } from '@/paraglide/runtime'
import appCss from '@/styles.css?url'
import { buildHreflangLinks } from '@/utils/hreflang'
import { seo } from '@/utils/seo'

export interface RouterAppContext { queryClient: QueryClient }

export const Route = createRootRouteWithContext<RouterAppContext>()({
  beforeLoad: ({ context }) => {
    context.queryClient.prefetchQuery(authQueryOptions())
    if (typeof document !== 'undefined') {
      document.documentElement.setAttribute('lang', getLocale())
    }
  },
  head: ({ match }) => {
    const hreflangs = buildHreflangLinks(match.pathname ?? '/')
    return {
      meta: [
        { charSet: 'utf-8' },
        { name: 'viewport', content: 'width=device-width, initial-scale=1' },
        { name: 'theme-color', content: '#ffffff' },
        ...seo({
          title: 'My App',
          description: 'One-line summary that shows up in Google and link previews.',
          image: 'https://myapp.com/og.png',
          url: 'https://myapp.com',
        }),
      ],
      links: [
        { rel: 'stylesheet', href: appCss },
        { rel: 'icon', type: 'image/png', sizes: '32x32', href: '/favicon-32x32.png' },
        { rel: 'icon', type: 'image/png', sizes: '16x16', href: '/favicon-16x16.png' },
        { rel: 'icon', href: '/favicon.ico' },
        { rel: 'apple-touch-icon', sizes: '180x180', href: '/apple-touch-icon.png' },
        { rel: 'manifest', href: '/site.webmanifest' },
        ...hreflangs.map(h => ({
          rel: h.rel,
          ...(h.hrefLang ? { hrefLang: h.hrefLang } : {}),
          href: h.href,
        })),
      ],
    }
  },
  component: RootComponent,
})
```

---

## Example 4 — Per-page override (for documentation)

This isn't something the skill writes, but it's worth pointing the user at after setup. Per-page routes can override just the bits they want using the same `seo()` helper:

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

The router merges this with the root's head — `title`, `description`, OG, Twitter all override; favicon links and the manifest entry stay because they only live at root.
