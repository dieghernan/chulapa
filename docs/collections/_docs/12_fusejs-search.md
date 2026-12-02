---
title: Enable local search
subtitle: Add a search page to an existing site
excerpt: Configure MiniSearch, Fuse.js, Lunr.js or Simple-Jekyll-Search and verify the published index.
show_toc: false
tags: [docs, search, local-search]
show_tags: true
show_related: true
cloudtag_url: /docs/tags
---

Choose a local search provider to search your site without an account, API key
or extra Jekyll plugin. We recommend MiniSearch or Fuse.js. MiniSearch is
available in the development version; v2.3.0 offers Fuse.js. The
personal-blog template already uses Fuse.js. Reuse its search page if you
switch providers.

## Configure the search page

1. In `_config.yml`, edit the existing `search` section, or add it once if absent:

   ```yaml
   search:
     provider: fusejs
     landing_page: /search
   ```

   In the development version, use `minisearch` for MiniSearch. Lunr.js
   (`lunr`) remains available for existing sites but only receives fixes.
   Use `simplesearch` for Simple-Jekyll-Search.
   Keep any other search settings. If your current search has an established
   address, use that path for `landing_page` and for the page below.
2. Find your existing search page and edit it. If there is none, create `search.md`
   at the site root, alongside `_config.yml`, with this complete content:

   ```yaml
   ---
   layout: search
   title: Search
   permalink: /search
   ---
   ```

   Keep only one page at this output address. The page's `permalink` must match
   `search.landing_page`. For a site under `/my-blog`, use `/search` in both
   settings; the theme adds the site's `baseurl`.
3. Save your changes on the publishing branch. Wait for **Actions** to finish,
   then open the search address directly. For a site at
   `https://ana.github.io/my-blog`, open `https://ana.github.io/my-blog/search`
   (or your chosen landing path).

Create the search page separately from the provider settings. In the
development version, the classic navbar and desktop `dual` navbar show a
Search link whenever a provider is configured. In v2.3.0, those navbar modes
also require `navbar.nav` or an enabled theme selector. Use the search page's
direct address when the link is absent.
The `search` layout supplies its own interface; extra page-body text is not displayed.
{: .alert .alert-info .p-3 .mx-2 .mb-3}

## Check a result

Search for a distinctive word from a published article's title. Follow the result
and check that it opens the correct article, including on a repository-based site.
Clear the search field and check that the results clear.

If the search page is missing, check its published address and the two matching
settings above. If a document is absent from results, check its date, publishing
status and any `include_on_search: false` in its front matter or defaults. Content
changes enter the search index during the next site build; republish after edits.

For word limits and attribution, see the [search reference](./02-config#search-engines).
Try the demos for [MiniSearch](../demo/search_minisearch), [Fuse.js](../demo/search_fusejs),
[Lunr.js](../demo/search_lunr) or [Simple-Jekyll-Search](../demo/search_simple).
For hosted providers, see [Google Custom Search](./36-google-search) or
[Algolia](./37-algolia-search).

## How results match

In the development version, MiniSearch, Fuse.js and Lunr.js share one index,
`/assets/search.json`, and the same results page:

- **Every word must match** with MiniSearch and Fuse.js, in any field. The word
  you are typing also finds longer words, words of five letters or more
  tolerate a typo, and accents and capitals are ignored: `busqueda` finds
  "Búsqueda". Lunr.js finds documents that match any word and does not ignore
  accents.
- **Titles weigh most**, then tags and categories, then the subtitle and
  excerpt, then the text. The page shows up to 50 results, highlights the
  matching words and shows the text around them.
- **Searches can be linked.** The search page keeps the query in its address,
  such as `/search?q=footer`, and runs it when the page opens. A search box on
  another page, such as the 404 page, shows the first 8 results and a
  **See all results** link to the search page, which Enter also opens. It
  leaves the page's address unchanged.
- **The index** holds each page's title, subtitle, excerpt (or `description`),
  tags, categories and the first `search.maxwords` words of its text, without
  the series navigation. It leaves out dates, pages without a `title`, pages
  with `include_on_search: false` and pages with `robots: noindex`.
- **The search library** loads from jsDelivr the first time a visitor uses the
  search box, so search needs a network connection. Browsers check the
  library's integrity, and a later search tries again if the library failed
  to load. Search works in current browsers, including Safari 16.4 or later.

## Copied search pages

If you copied a search layout or page into your site, compare it with the
current demo source, for example
[MiniSearch](https://github.com/dieghernan/chulapa/blob/main/docs/_pages/demo_searchminisearch.html).
In the development version, a search page includes
`{% raw %}{% include search/local.html mode="page" %}{% endraw %}` and loads
`assets/js/chulapa_search.js`, which loads the index and the library itself.
Without `mode="page"`, the include gives a box for another page, such as a
404 page, that links to the search page. Pages that still include
`search/lunr.html` or `search/fusejs.html` use the new search automatically. The older `lunr-search.js`, `fusejs-search.js` and
store scripts remain for copies that build their own search box, but no longer
receive improvements.

In **v2.3.0**, Fuse.js is updated to 7.5.0. Its corrected relevance
scores can change result ordering and the number of results shown. The standard
search layout handles the update automatically. If you copied a Fuse.js search
page or adapter into your site, update it from the
[v2.3.0 demo source](https://github.com/dieghernan/chulapa/blob/v2.3.0/docs/_pages/demo_searchfusejs.html)
and [adapter](https://github.com/dieghernan/chulapa/blob/v2.3.0/assets/js/fusejs/fusejs-search.js):
the adapter must load with `type="module"` and imports Fuse.js itself. Remove
the old separate `fuse.min.js` script tag. Serve the page through Jekyll or your
published site; opening the HTML directly with `file://` does not support this
module loading.
