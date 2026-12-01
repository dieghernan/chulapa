---
title: Enable Lunr.js search
subtitle: Configure local search on an existing site
tags: [docs, search, local-search]
show_tags: true
show_related: true
cloudtag_url: /docs/tags
---

Use `search.provider: lunr` in `_config.yml` to enable Lunr.js. The search
index is built with your site, and the browser loads Lunr.js the first time a
visitor searches. See the [Lunr.js demo](../demo/search_lunr).

Lunr.js is no longer maintained upstream, so the theme keeps it for existing
sites and only fixes errors. For a new search, we recommend MiniSearch
(development version) or Fuse.js, which require every word to match and ignore
accents. To switch, change `provider: lunr` to `minisearch` or `fusejs` and
keep your search page.
{: .alert .alert-info .p-3 .mx-2 .mb-3}

## Configure the provider and page

Follow [Enable local search](./12-fusejs-search#configure-the-search-page).
Use `provider: lunr` in that example and keep your existing search URL.

## Publish and verify

Follow [Check a result](./12-fusejs-search#check-a-result) to test the
published index. See [how results match](./12-fusejs-search#how-results-match)
and the [search reference](./02-config#search-engines) for word limits and
attribution.
