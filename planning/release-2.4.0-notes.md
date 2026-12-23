# Chulapa v2.4.0

## Added

- Search your site with MiniSearch: set `search.provider: minisearch`. MiniSearch and Fuse.js are the recommended local providers; Lunr.js stays available and only receives fixes. [Local search](https://dieghernan.github.io/chulapa/docs/12-fusejs-search)
- Embed Spotify tracks, albums and playlists with `snippets/spotify.html`. [Spotify embeds](https://dieghernan.github.io/chulapa/docs/04-layouts#spotify-embeds)
- Describe gallery and carousel images with `image_alts`, and name each carousel with `label`. [Galleries](https://dieghernan.github.io/chulapa/docs/29-add-gallery) · [Carousels](https://dieghernan.github.io/chulapa/docs/30-add-carousel)

## Changed and fixed

- MiniSearch, Fuse.js and Lunr.js share one index and one script, load only when a visitor searches and support linked searches with `?q=`.
- Generate heading permalinks at build time, so they work without JavaScript. [#234](https://github.com/dieghernan/chulapa/issues/234)
- Improve the contrast and names of shared components in every skin: heroes, footers, pagination, table headers, the floating menu and navigation landmarks. [#235](https://github.com/dieghernan/chulapa/issues/235)
- Stop showing the build date for documents without a `date`.
- Keep wide tables, long URLs and code with line numbers within the page on phones.
- Declare `bigdecimal` in the example Gemfiles for Ruby 3.4. [#239](https://github.com/dieghernan/chulapa/issues/239)

## Upgrade checks

- Try your usual searches: with Fuse.js, every word must now match. Update copied search pages.
- Add descriptions to informative gallery images. Images without one get an empty alternative.
- Give a `date` to collection documents that should appear by date.
- Custom CSS that selects a menu by `aria-label` needs the names `Primary navigation` and `Site menu`.

## chulapa2

[chulapa2](https://github.com/dieghernan/chulapa2), the successor built on Bootstrap 6, is available as an alpha preview. Chulapa remains the stable choice and still gets fixes. [Should I use Chulapa or chulapa2?](https://dieghernan.github.io/chulapa/docs/05-faq#should-i-use-chulapa-or-chulapa2)

[Migration guide](https://dieghernan.github.io/chulapa/docs/07-migration#upgrade-to-v240) · [Full changelog](https://github.com/dieghernan/chulapa/blob/v2.4.0/CHANGELOG.md)
