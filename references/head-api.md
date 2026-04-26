# TanStack Start `head()` API reference

Quick reference for the document head API used by `createRootRoute()` and `createFileRoute()`. Read this when you need to know exactly what shape an entry takes or how nested routes interact.

## Where it's defined

The `head` option lives on every route. It's a function that receives match context and returns an object:

```ts
export const Route = createRootRoute({
  head: ({ match, params, loaderData }) => ({
    meta: [...],
    links: [...],
    scripts: [...],   // optional — injects into <head>
    styles: [...],    // optional — inline styles in <head>
  }),
  component: RootComponent,
})
```

The framework collects `head()` outputs from every matched route (root → leaf), merges them, dedupes by key, and renders them at the `<HeadContent />` mount point in the root component.

> **The root component MUST render `<HeadContent />` inside `<head>` and `<Scripts />` at the end of `<body>`.** Without `<HeadContent />`, the merged tags are computed but never inserted into the document.

## Meta entries

Each entry is a flat object with one of these shapes:

| Shape                              | Renders                                              |
| ---------------------------------- | ---------------------------------------------------- |
| `{ title: 'My Page' }`             | `<title>My Page</title>`                             |
| `{ charSet: 'utf-8' }`             | `<meta charset="utf-8">`                             |
| `{ name: 'x', content: 'y' }`      | `<meta name="x" content="y">` (used by description, viewport, twitter:\*, theme-color) |
| `{ property: 'x', content: 'y' }`  | `<meta property="x" content="y">` (used by Open Graph: og:\*) |
| `{ httpEquiv: 'x', content: 'y' }` | `<meta http-equiv="x" content="y">`                  |

**Dedup key:**

- For `title` entries: the literal key `title` (only one wins — the deepest match).
- For `name` entries: the value of `name` (deepest match wins).
- For `property` entries: the value of `property` (deepest match wins).
- `charSet`, `viewport` (which is just `name="viewport"`), `httpEquiv`: same — by their key/name.

That means a child route can override the root's title by returning `{ title: 'Post Title' }` from its own `head()` — the root's title is dropped.

## Link entries

Each entry maps to a `<link>` attribute set:

| Field              | Common values                                                  |
| ------------------ | -------------------------------------------------------------- |
| `rel`              | `'icon'`, `'apple-touch-icon'`, `'manifest'`, `'stylesheet'`, `'canonical'`, `'alternate'`, `'preconnect'` |
| `type`             | `'image/png'`, `'image/svg+xml'`, `'text/css'`                 |
| `sizes`            | `'16x16'`, `'32x32'`, `'180x180'`                              |
| `href`             | URL                                                            |
| `hrefLang`         | `'en'`, `'de'`, `'x-default'` (with `rel: 'alternate'`)        |
| `media`, `as`, `crossOrigin`, etc. — any HTML link attribute is supported |

Links **do not dedupe**. A child route adding a `rel="canonical"` link does not remove the root's. Be deliberate about where canonicals live (almost always per-page, not at root).

## Script entries

Used to inject `<script>` tags into `<head>` (separate from `Route.scripts` which targets `<body>`):

```ts
scripts: [
  { src: 'https://example.com/analytics.js', async: true },
  { children: 'window.gtag = ...' }, // inline
]
```

For pre-hydration scripts that should run once and then disappear (theme-flash prevention, locale boot), prefer `<ScriptOnce>` rendered inside the component tree — the API doc covers it under SSR.

## Reading match context

The function receives an object with:

- `match` — the current route match (has `pathname`, `params`, `search`, etc.)
- `params` — typed route params
- `loaderData` — whatever the route's `loader` returned (or `undefined` if no loader)

A common pattern is reading `loaderData` to set page-specific OG tags:

```ts
head: ({ loaderData }) => ({
  meta: seo({
    title: loaderData.post.title,
    description: loaderData.post.excerpt,
    image: loaderData.post.coverImage,
  }),
}),
```

`head()` runs both during SSR (so social crawlers see the right tags) and on the client during navigation. Don't access `window` or `document` inside it.

## What this skill writes

- **`__root.tsx`**: site-wide defaults — favicons, manifest, baseline `seo()` call. Always present.
- **Page routes**: untouched by this skill. Users add per-page `head()` calls themselves using the `seo()` helper to override `title`/`description`/`image`.
