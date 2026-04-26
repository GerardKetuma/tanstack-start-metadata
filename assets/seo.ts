/**
 * Build an array of meta entries for a TanStack Start route's `head()` function.
 *
 * Returned entries cover:
 *   - `<title>` and `<meta name="description">`
 *   - Open Graph (`og:type`, `og:title`, `og:description`, `og:image`, `og:url`)
 *   - Twitter Cards (`twitter:card`, `twitter:title`, `twitter:description`, `twitter:image`, `twitter:site`, `twitter:creator`)
 *
 * Spread the result into `head().meta`. Per-route `head()` calls can override
 * `title` and `description` by passing different values — TanStack Router
 * dedupes by `name`/`property` and the deepest match wins.
 *
 * @example
 *   import { seo } from '@/utils/seo'
 *
 *   export const Route = createFileRoute('/posts/$postId')({
 *     loader: ({ params }) => fetchPost(params.postId),
 *     head: ({ loaderData }) => ({
 *       meta: seo({
 *         title: loaderData.title,
 *         description: loaderData.excerpt,
 *         image: loaderData.coverImage,
 *       }),
 *     }),
 *   })
 */
export function seo(opts: {
  title: string
  description?: string
  keywords?: string
  /** Absolute URL preferred (https://...). Relative paths under `/public` work for same-origin previews but most crawlers want absolute. */
  image?: string
  /** Canonical URL for this page. Crawlers use it for OG and to dedupe variants. */
  url?: string
  /** Twitter handle without the `@`. Set once at the root and inherited. */
  twitterHandle?: string
}) {
  const { title, description, keywords, image, url, twitterHandle } = opts

  const tags: Array<Record<string, string>> = [
    { title },
    { name: 'twitter:title', content: title },
    { name: 'twitter:card', content: image ? 'summary_large_image' : 'summary' },
    { property: 'og:type', content: 'website' },
    { property: 'og:title', content: title },
  ]

  if (description) {
    tags.push(
      { name: 'description', content: description },
      { name: 'twitter:description', content: description },
      { property: 'og:description', content: description },
    )
  }

  if (keywords) {
    tags.push({ name: 'keywords', content: keywords })
  }

  if (image) {
    tags.push(
      { name: 'twitter:image', content: image },
      { property: 'og:image', content: image },
    )
  }

  if (url) {
    tags.push({ property: 'og:url', content: url })
  }

  if (twitterHandle) {
    tags.push(
      { name: 'twitter:site', content: `@${twitterHandle}` },
      { name: 'twitter:creator', content: `@${twitterHandle}` },
    )
  }

  return tags
}
