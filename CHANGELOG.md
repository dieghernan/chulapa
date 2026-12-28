## Unreleased

### Fixed

-   Keep the permalink icon of a heading on the same line as its last word, instead of leaving an empty line below headings that fill their line.

-   Give navbar links, their hover color and the brand at least 4.5:1 contrast by default. On mid-tone backgrounds, such as Bootstrap's blue without a skin, Litera, United or Yeti, the navbar text is now dark instead of white. Colors set by a skin or in `vars` are kept (#235).

-   Use the site author's name when a page's `author` map sets only a `location` or an `avatar`, instead of showing an empty name (#235).

-   Label the blog pagination "Blog pages" in the example templates, mark the current page with `aria-current="page"` and let the keyboard reach the **First** link. Sites that copied `blog/index.html` need to copy these changes (#235).

-   Stop a Sass contrast warning when building the GitDev Dark skin (#235).

-   Color HTML entities, such as `&amp;`, in code blocks with the `cobalt2`, `cran`, `night-owl`, `oksolar`, `panda`, `selenized`, `skeletor` and `stackoverflow` highlighters, which styled the exception token by mistake.

## v2.4.0 (2026-12-23)

### Added

-   Embed Spotify tracks, albums and playlists using the `snippets/spotify.html` include, with a direct link for feed readers.

-   Add MiniSearch as a local search provider with `search.provider: minisearch`. MiniSearch and Fuse.js are the recommended local providers; Lunr.js stays available for existing sites and only receives fixes.

### Changed

-   Rebuild local search on chulapa2's search backend. MiniSearch, Fuse.js and Lunr.js share one index, `/assets/search.json`, the `search/local.html` include and `assets/js/chulapa_search.js`, which loads the index and the library from jsDelivr at a fixed version, checked with SRI, the first time a visitor searches.
    -   With MiniSearch and Fuse.js, every word must match, in any field. The word being typed also finds longer words, words of five letters or more tolerate a typo and accents are ignored. Fuse.js results and their order change.
    -   All three weigh the title most, then tags and categories, then the subtitle and excerpt, then the text. The page shows up to 50 results, marks the matching words and shows the text around them.
    -   The search page keeps the query in `?q=`, so searches can be linked. A search box elsewhere, such as on the 404 page, shows the first 8 results with a **See all results** link, and Enter opens the search page. A failed library load shows a message, and the next search tries again.
    -   The index leaves out pages without a `title`, pages with `robots: noindex`, dates and the series navigation, which `snippets/series-chapters.html` marks with `<!-- chulapa-search-skip -->`. Titles are plain text.
    -   `search/lunr.html`, `search/fusejs.html` and the `lunr-store.js` and `fusejs-store.js` scripts remain for copied search pages and use the same index.

-   Generate heading permalinks when the site is built instead of with JavaScript, so they work without scripts. Each link names its section for screen readers, while the heading keeps its own text as its accessible name, and headings with the `no_anchor` class are skipped (#234).

-   Use the skin's `primary` color for `callout-important` and `danger` for `callout-caution`, so the strongest warning gets the alarm color.

### Fixed

-   Keep floating menu links readable while the hover fill is behind them, including the current page's link and the color theme selector, and apply the same fill to links that receive keyboard focus. Their text reaches at least 4.5:1 in every skin (#235).

-   Draw the floating menu button with a border, and use the navbar brand color for its icon and border when the configured `navbar-chulapa-toggler-color` or `navbar-chulapa-toggler-border-color` falls below 3:1 against the button (#235).

-   Name the navigation landmarks "Primary navigation" and "Site menu" for screen readers. A brand logo next to a brand title is decorative, and a logo on its own is named after the site instead of "NavbarLogo" (#235).

-   Leave the `/subscribe/` page out of the local search index, which stored its "No entries yet." message (#235).

-   Wrap words longer than the line, such as URLs, in page content instead of widening the page on phones.

-   Stop downloading the hidden article photo and author avatar that Microformats use, unless the page also shows them.

-   Use YouTube's `hqdefault` thumbnail, which every video has, in the metadata of deferred videos. `video_res` now only sizes the visible preview.

-   Restore Minco's Nunito body font from Top Hat and Solar's Source Sans Pro from Bootswatch v4.

-   Use Source Sans Pro in Solar.

-   Show the deferred YouTube play button only once it works. Without JavaScript, the link to the video remains available.

-   Declare `bigdecimal` in the example Gemfiles so fresh Jekyll builds on Ruby 3.4 can load Liquid 4 (#239).

-   Give each local search box on a page its own input, results and status so its label and screen reader announcements stay associated with that box.

-   Load Lunr.js at a fixed version (2.3.9), checked with SRI, instead of the latest unpkg release. A typed `*` or a leading space no longer returns every document, and searching for the current year no longer lists every undated document.

-   Stop loading a Google Fonts stylesheet for the Fuse.js attribution, which did not use it.

-   Keep tables as tables so their rows fill the article column. Layouts wrap content tables in `.table-responsive` to scroll wide tables sideways, and screen readers keep announcing them as tables (#235).

-   Leave collection documents without a `date` out of the archive unless `include_missdates` is set, and list them last in a group labeled "Undated", without a date. The group keeps its `#NA` anchor. Jekyll gives these documents the build time as their date, so the archive used to show them under the current year with the build date (#235).

-   Show no date for collection documents without a `date` in card indexes, simple lists, tag and category clouds, and related and random cards, instead of the build date that Jekyll assigns to them (#235).

-   Use no build date for collection documents without a `date` in the page header, `article:published_time`, JSON-LD `datePublished`, citations and feeds. With `show_date`, the header shows only `last_modified_at`. Citations use `n.d.`. Tag and category clouds and related and random cards list them after dated documents instead of first. Feeds include such a document only when it sets `last_modified_at`, which becomes its feed date and order; Atom and JSON Feed omit its publication date (#235).

-   Write a comma before the ampersand in APA citations with two authors, and keep balanced braces in BibTeX values, such as `R for {GIS}`, so they protect capitalization. Unbalanced braces are still escaped (#235).

-   Describe gallery and carousel images with the `image_alts` include parameter, a map from each image's site-relative path or URL to its alternative text, for example `image_alts=site.data.gallery_alts`. Images without an entry get an empty alternative instead of a numbered placeholder such as `Masonry Item #1`. Name each carousel with `label`, `Images` by default (#235).

-   Land **Skip to content** before the optional header of `minimal` pages with `show_header: true`, so it no longer skips the page title (#235).

-   Give the white title and subtitle of `hero` and `splash` headers with a photo a centered dark halo instead of an offset shadow, so they stay readable on light photos (#235).

-   Add `rel="me"` to author card profile links only on the home page and only for the site author. Articles, including guest posts, keep the links as `u-url` without claiming them as the site's identity (#235).

-   Add `VideoObject` JSON-LD to video embeds only when they have a `name`, a thumbnail and an `upload_date`, which Google requires for video results. The player and its microdata are unchanged (#235).

-   Ignore the empty link that Kramdown's `header_links` option adds to each heading, so headings keep a single permalink and table of contents entries no longer nest a link inside their own link. The configuration guide now lists the Kramdown and Liquid options that break the theme (#235).

-   Fix code blocks with line numbers (`linenos` or Kramdown's `line_numbers`). The numbers no longer get content table borders and padding or a smaller font, sit in a column with a faint rule, and are left out by the copy button. Lines marked with `mark_lines` now span the block, and styles without a marked-line color get a light tint.

-   Wrap an image and its `{: .caption}` paragraph in a Bootstrap figure (`.figure`, `.figure-img`, `.figure-caption`) in the `default` and `landingpage` layouts, so the caption is associated with its image and aligned to its width, including under narrow images (#235).

-   Add Google Scholar tags whenever the layout shows the citation, including custom layouts that inherit `default`, instead of only for `layout: default` (#235).

-   Use the site author when a page's `author` is a plain string or an empty map, so the author card, metadata, JSON-LD, Microformats, feeds and citation name the same person. An empty map no longer makes feed entries anonymous. Use `citation.author` for citation-only names (#235).

-   Include chapters marked `published: false` in the series index, progress and Previous and Next links when Jekyll runs with `--unpublished` (#235).

-   Keep code blocks with line numbers (`linenos`) intact when the HTML is compressed. The `compress` layout no longer drops the outer `<pre>` or the markup after the inner line-number blocks (#235).

-   Remove entry thumbnails in tag and category clouds, archives, simple lists and card indexes from the Tab order and the accessibility tree, so each entry has a single link through its title (#235).

-   Name the related and random article navigation "Related articles" and "Random articles" for screen readers (#235).

-   Keep the case of English dates and capitalize German weekday and month names in `snippets/datetranslate.html` (#235).

-   Keep commas within tag and category labels and give similar labels distinct, keyboard-operable links from clouds and article badges.

-   Give the hero header, landing page, table headers, pagination and previous/next hover states, and footer text and links at least 4.5:1 contrast in every skin. Colors that a skin or `vars` set explicitly are kept (#235).

-   Keep callout titles and body text readable against their tinted backgrounds across skin palettes.

-   Omit video players and structured data when the file or provider identifier is missing or the provider is unsupported.

-   Keep skin previews usable when Leaflet or its map tiles fail to load and provide a direct OpenStreetMap link.

-   Use inline SVG icons for search, including the documentation demos, and the color theme selector so their icons and spacing are available before Font Awesome loads.

-   Keep wide Mermaid diagrams readable in a horizontally scrollable area and update diagram colors when the skin changes during rendering.

-   Improve the contrast of Mermaid labels, nodes and group outlines across skin palettes.

-   Serve minified copies of the shared navigation and content JavaScript.

-   Reduce navigation shifts while fonts load in the authored skins with measured width changes.

-   Make adjacent-page titles clickable and truncate long titles visually within equal-width previous and next links.

-   Reserve space for the Light/Dark/Auto selector during startup so it does not move the other navigation links.

-   Show Search in the classic and desktop dual navbars without custom menu entries and keep the sidebar TOC button out of the Tab order until it works.

-   Keep Algolia results visible when the index omits a highlighted title.

-   Use the page language for displayed publication and update dates when a page overrides the site locale.

-   Use the published URL for comments on pages without a Jekyll ID, preserve quoted Cusdis titles and label the Cusdis iframe for screen readers.

-   Keep post sharing icons aligned across viewports, show a Bluesky text link with Font Awesome 5 and preserve special characters in share links and footer email subjects.

-   Wrap long breadcrumbs, skip parent entries with blank URLs and keep the publication date visible when the modification date is blank.

-   Preserve percent-encoded values in canonical URLs and the sharing links and metadata that use them.

-   Align the footnote separator with the article and give notes the same side padding as blockquotes. Reduce the list indentation and the space between notes.

-   Apply the intended body fonts in the Media (Source Serif 4) and Pear (Source Sans 3) skins, which previously fell back to system fonts.

## v2.3.0 (2026-11-20)

### Added

-   Add five CSS callouts with automatic titles, Font Awesome icons and skin colors.

-   Add optional series badges, collapsible indexes, progress bars, and Previous and Next controls for pages and posts. Each series can order its pages independently, render Markdown and HTML in its visible name, and customize its counter and index labels. Publish valid series memberships in JSON-LD, including on the home page.

-   Add optional Google Scholar metadata for citable posts using `google-scholar: true`, with Quarto-style fields for PDF links, publication dates and bibliographic identifiers.

-   Add an opt-in citation block with simplified APA and expandable BibTeX for web posts and journal articles using Quarto-style front matter (#208).

-   Publish JSON Feed 1.1 at `/feed.json` and a browser subscription page at `/subscribe/` with links to all three formats.

-   Expose the representative image of page-level Microformats2 entries as hidden `u-photo u-featured` metadata, using page Open Graph and header images before the site image and keeping image descriptions tied to the selected source (#193).

-   Generate JSON-LD for supported video embeds using existing metadata inputs, shared microdata identities and canonical page links, without changing deferred playback or adding configuration.

-   Connect JSON-LD website, page, author, publisher and breadcrumb entities, enrich posts with language, tags and categories, link article pages to their main article and first valid article image, and describe built-in collection indexes with lists matching their displayed documents and their item counts. Resolve author profiles consistently using existing profile URLs, keep publishers independent, omit missing optional metadata and identify page-specific primary images.

-   Generate an alternative `/sitemap.txt` with absolute canonical URLs for output collections and HTML pages, respecting `sitemap: false`. Document publishing checks and differences from `jekyll-sitemap` in the [search visibility guide](https://dieghernan.github.io/chulapa/docs/65-search-visibility#text-sitemap-development).

### Changed

-   Update Bootstrap to 4.6.2 and Popper.js to 1.16.1 across the theme's bundled assets and CDN loading, align the browser test dependencies and documentation references, and keep the Google search demo on the same versions.

-   On narrow screens, place the author's location and links below the name across all skins and wrap long names within the author card.

-   Remove individual skin credits from the site footer. Skin authors remain credited in the skin gallery.

-   Include excerpts and full articles in separate RSS fields, record available modification dates and derive the Atom feed update time from its entries.

-   Expand the documentation chatbot to the visible mobile viewport and enlarge its desktop panel for easier reading.

-   Style excerpts in Algolia, Lunr/Fuse and Simple-Jekyll-Search results as bordered blocks; preserve Algolia excerpts when highlight data is unavailable.

-   Load Font Awesome Free 7 by default. Existing version overrides still work. Hosted v4 compatibility styles now match the selected version. Sites using a kit manage v4 compatibility in the kit settings.

### Fixed

-   Keep clipboard feedback free of tooltip errors when Popper fails to load, while supporting both separate Bootstrap scripts and its bundle (#219).

-   Resolve relative links and fragments in Algolia result excerpts against the source article instead of the search page, preserving highlighting and existing absolute links.

-   Keep Auto's Info and the fallback skin's Success/Info badge hover labels readable, and align fallback button contrast corrections with Bootstrap 4.6.2.

-   Keep tag and category badges aligned with their icons and wrap long badge groups across lines without displacing the icon or reflowing the badge indentation.

-   Emit JSON-LD `dateModified` only when `last_modified_at` is set instead of reusing the publication date.

-   Align the post author's name with the location and links on small screens when the author has no avatar.

-   Use the same compact spacing and link styling in the built-in and kramdown tables of contents across all skins.

-   Match APA 7 italics for blog posts and standalone webpages in visible citations.

-   Avoid empty slug warnings when a citable post uses its generated BibTeX key (#213).

-   Render feed metadata titles and subtitles and RSS channel and image descriptions as plain text, preserving inline formatting in article subtitles.

-   Show the RSS channel title without a trailing separator when there is no subtitle, and include the full article only once when there is no excerpt.

-   Label unnamed Atom guest authors as Guest author and retain their profile URL when available.

-   Honor the configured reading speed in Atom and RSS and round partial minutes up.

-   Correct ampersand escaping in RSS titles and Atom link titles, preserve complete category names and use absolute links in syndicated documentation posts (#209).

-   Place the search icon before its label in the classic navbar and full-page search headings.

-   Show the classic navbar's Search label while collapsed and hide it at the configured expansion breakpoint, with one accessible name at every size.

-   Show available card images on small screens and omit the image column when a card has no image.

-   Update Fuse.js search to 7.5.0 with module loading, keeping the standard page and demo aligned. Corrected relevance scores can change result ordering and the number of results shown.

-   Keep the Google search attribution legible on dark backgrounds and let the Fuse.js attribution icon follow the skin's text color.

-   Keep the Algolia attribution legible when switching skins, using a local SVG that follows the skin's text color and retains visible keyboard focus.

-   Preserve per-entry authorship in collection listings and hidden-author pages, prioritize configured Atom author profile URLs and include known author names in RSS without changing visible cards (#199).

-   Keep the theme selector icon width consistent across Light, Dark and Auto in all skins, preventing shifts caused by the different icon widths.

-   Improve navigation, text-link interaction states, badges, outline buttons and contextual card text/links across the 16 dieghernan skins, including Listen's Primary card. Keep navigation defaults adaptive to configured backgrounds, preserve explicit text colors and custom semantic palettes, and leave third-party skins unchanged.

-   Restore visible keyboard focus on the light/dark/auto selector across classic, floating and dual navigation, using a two-color indicator.

-   Avoid doubled slashes in Algolia result links on sites without a repository path, and align the generated head opening and default custom head comments.

-   Prevent theme image rounding from creating artifacts in Leaflet map tiles and markers.

-   Update the documentation homepage's social preview to 1200 × 630 pixels, provide image dimensions and alternative text, complete Twitter Card metadata, and add an SVG favicon with dark-mode support.

-   Correct Solar's displayed skin name.

## v2.2.0 (2026-10-21)

### Added

-   Standardize skin catalog images and activation guidance with shared preview generation and documentation templates, showing each skin's default Chulapa navbar.

-   Add Cerulean, Litera and Pulse using original Bootswatch 4.6.2 Sass, preserving their palettes, typography and component styling, with catalog previews and documented contrast limitations.

-   Add an opt-in light/dark/auto skin selector to classic, floating and dual navigation, preserving preferences and applying the selected skin before the first paint (#165).

-   Support opt-in GoatCounter analytics with a public HTTPS endpoint, loaded asynchronously only for production builds.

-   Add opt-in PhotoSwipe image viewers to masonry galleries and carousels with lazy loading, keyboard and touch controls, reduced-motion support and original-image fallbacks.

-   Highlight the current section in in-page, sidebar and kramdown tables of contents while scrolling, with accessible current-location links and unchanged keyboard navigation.

-   Mark archive, category and tag indexes and the pagination example as Microformats2 feeds with structured entries, without additional configuration.

-   Provide complete personal blog, technical blog, portfolio and project starter examples with a start guide and YAML demos.

-   Render Mermaid diagrams with `mermaid: true`, loading the library only on enabled pages containing diagrams and preserving source when rendering fails.

### Fixed

-   Keep live theme selector styles conditional on dark-mode configuration, including standalone skin preview stylesheets, while retaining the always-visible component demo.

-   Generate both dark stylesheets under `assets/css/dark/`, moving the dark highlighter to `dark/highlighter.css` and updating paired loading and fallback checks.

-   Limit button palette corrections to unchanged stock colors, respect configured semantic colors and page backgrounds, and keep Auto-specific button styles out of Autothemer palette filling for other skins.

-   Restore original light labels on filled skin buttons consistently across interaction states, and improve low-contrast outline labels and borders on each skin’s page background while preserving global palette colors. Bring all eight solid-button variants in the 16 original dieghernan skins to AA text contrast in normal, hover, focus and active states; also adjust Hootstrap Primary. Keep Listen’s readable dark labels and Chulapa Success’s pastel resting fill. Other authors’ original filled-button limitations remain intentional.

-   Restore readable Flatly alert text on Bootstrap’s pale contextual backgrounds, including inline code and links in hover/focus states, without changing the palette.

-   Choose linked badge hover/focus text from the darkened background so labels retain contrast when the pointer or keyboard focus enters the link.

-   Improve bundled skin contrast with small palette and YIQ threshold adjustments while preserving original primary colors and skin identity. Keep dim-skin link accents and semantic text readable, and preserve previously readable button interaction states. Some original combinations remain below 4.5:1; custom colors and component states still require review.

-   Make available Previous/Next document links keyboard reachable, omit interactive missing neighbors, and keep default-layout headings inside main while excluding theme TOCs from editorial Microformats content. Preserve inherited listing feeds.

-   Keep skin switching functional when imported Google Fonts CSS fails, preserving the skins' font imports and standalone previews. Verify completed theme CSS before activation and retain safe recovery for missing or incomplete skin/highlighter sheets.

-   Encode Cactus conversation identifiers without forbidden characters or path collisions and include `baseurl` in Welcomments form permalinks; review existing Cactus thread mappings before upgrading (#125).

-   Respect each document's `show_date: false` in tag/category cloud entries and their aliases, hiding fallback publication dates while preserving reading time (#154).

-   Render the classic-navbar demo with the same menu component and shared script dependencies as the theme, preserving native dropdown controls and configured expansion.

-   Give the sidebar TOC trigger a theme-specific ID so it does not intercept links to the `demo` tag or category group.

-   Match tag and category badge links to cloud group IDs for names containing `demo`, without rewriting those names to `dmo`.

-   Related and random cards respect a candidate's `show_date: false`, allowing undated documentation to hide Jekyll's fallback build date.

-   Keep Chulapa skin dropdown navigation buttons in the same font as menu links, excluding them from the general heading-font button rule.

-   Use Font Awesome play/pause icons for carousel motion controls, preserving accessible action names and visible symbols when icon assets are unavailable.

-   Preserve skin-defined navbar typography, capitalization, text shadows and borders on native dropdown buttons, allowing direct custom `.nav-link` rules to override their defaults.

-   Trim video names before applying accessible-label fallbacks, including whitespace-only values supplied by Liquid captures or legacy deferred-player markup.

-   Initialize carousels and react to reduced-motion preference changes when browsers expose only the legacy media-query listener API.

-   Initialize cached carousels rendered directly by custom layouts, sharing their deferred controller module, and derive thumbnail link names from rendered Markdown titles.

-   Keep closed lateral TOCs outside the focus order, support Escape with focus restoration, and enlarge their controls. Provide carousel pause/start controls and accessible indicators, respect reduced-motion preferences and keyboard interaction, identify video players by name and wrap long headings when text is enlarged.

-   Improve list and search heading structure, name collection thumbnail links, announce local search result counts, label the Welcomments comment field and avoid empty author landmarks. Mark current navbar destinations and use native buttons for dropdowns and carousel controls while preserving their appearance.

-   Keep custom search demos and the Lunr-enabled 404 page functional with the shared search helper and one copy of common JavaScript dependencies.

-   Initialize floating navigation on search pages without loading the content script, and retain initial menu focus while visibility animates.

-   Keep code copying and accessible feedback available without jQuery or Bootstrap, reuse the maintained implementation for the legacy clipboard asset, and avoid accidental heading and code globals.

-   Correct two-character search highlighting, validate Cusdis resize messages against the comment iframe, and retain a baseurl-aware home link when 404 suggestions cannot read a usable sitemap.

-   Insert deferred YouTube players on activation without a player API race, prevent duplicate players and provide a no-JavaScript video link.

-   Keep the single eligible document in random recommendations instead of rendering empty cards.

-   Respect the selected `index_sort` field in collection card indexes, internal masonry galleries and carousels; show all current demos in ascending filename order on the demo index.

-   Associate Google and simple search labels with their input and load Lunr/Fuse attribution styles from stylesheets rather than body style blocks.

-   Give navbar dropdowns a valid named group role, move no-JavaScript navigation styles into the head and remove redundant void-element slashes, JavaScript types and the empty comments section warning from theme templates.

-   Name the lateral table of contents and footer link navigation for assistive technology, using a native navigation element for footer links.

-   Close the Cactus comments container correctly so browsers do not need to repair the footer structure.

-   Preserve publication dates on updated pages and author profile URLs in Microformats2, and stop declaring automatic entries for unrestricted minimal layouts ([#86](https://github.com/dieghernan/chulapa/issues/86)).

-   Make floating navigation operable with keyboard input, reveal focused heading permalinks, name card image links and improve text link contrast in the Chulapa, Navi, Journal and Flatly skins.

-   Header project links no longer announce themselves as disabled buttons to assistive technology.

-   Code copy buttons wait for clipboard writes, report failures and no longer clear the clipboard before copying.

### Changed

-   Reuse the Lunr index, share local search result rendering, debounce typing while searching immediately on Enter, and batch result insertion without changing providers or ranking.

-   Share script dependencies across document layouts, avoid unused theme-script preloads on search pages, reuse TOC heading measurements and coalesce chatbot scroll persistence.

-   Reuse fixed footer content and cloud entry rendering with the existing include cache, avoiding repeated Markdown conversion and reading-time calculation across labels and indexes without new settings.

-   Share Liquid collection, cloud and recommendation rendering, iterate only existing frequencies and sort each recommendation score group once. Equal-score documents with the same date may appear in a different order; settings, eligibility and date priority are unchanged.

-   Format generated head HTML, JSON-LD and fixed footer content consistently and preserve head and footer indentation when blank-line compression is enabled.

-   Add a skip link and visible keyboard focus, underline prose links and respect reduced-motion preferences without changing the lateral TOC's Tab behavior.

-   Serve the Chulapa font from the installed theme and load Cactus resources only on pages with comments enabled.

## v2.1.0 - 2026-10-08

### Fixed

-   `fa_kit_code` now loads the configured Font Awesome kit. The legacy `fa5_kit_code` setting remains supported and retains precedence when both are set.

-   Omit empty title separators, use the site title alone for `og:site_name` and remove obsolete `meta keywords` ([#80](https://github.com/dieghernan/chulapa/issues/80), [#81](https://github.com/dieghernan/chulapa/issues/81)).

-   Correct documentation examples, PageSpeed footnote formatting and responsive heading alignment in the minimal layout demo, clarify skin attribution and autothemer behavior, and exclude the auxiliary music scales widget from indexing.

-   Preserve filenames containing `index.html` in canonical URLs, breadcrumbs and feeds, and retain complete HTML meta descriptions to avoid splitting escaped entities ([#81](https://github.com/dieghernan/chulapa/issues/81)).

-   Avoid repeated subtitles and empty separators in metadata descriptions, and provide a populated category index and explicit search indexing settings in the documentation site ([#81](https://github.com/dieghernan/chulapa/issues/81)).

-   Correct video microdata URLs before and after deferred playback, remove unscoped search and comment properties and load the deferred player script from the installed theme ([#72](https://github.com/dieghernan/chulapa/issues/72)).

-   Consolidate page structured data, complete site name metadata and prevent empty breadcrumb names when the navbar brand contains only an icon ([#69](https://github.com/dieghernan/chulapa/issues/69)).
-   Validate Twitter/X profile URLs before attributing pages to an author and avoid attributing guest pages to the site author's profile ([#66](https://github.com/dieghernan/chulapa/issues/66)).
-   Prevent a JavaScript error on `minimal` pages without `maincontent` and load
    the script from the installed theme instead of the CDN ([#45](https://github.com/dieghernan/chulapa/issues/45)).

### Added

-   Set a page-level `canonical_url` shared by HTML, Open Graph, structured data, breadcrumbs and feeds ([#81](https://github.com/dieghernan/chulapa/issues/81)).

-   Override page language and Open Graph locales, list alternate locales and emit article dates, author profile URLs, sections and tags, including articles in other collections with `og_type` ([#80](https://github.com/dieghernan/chulapa/issues/80)).

-   Configure independent metadata titles with `seo_title` and `og_title`, and optional social image alt text, dimensions and MIME type ([#80](https://github.com/dieghernan/chulapa/issues/80), [#81](https://github.com/dieghernan/chulapa/issues/81)).

-   Override page metadata with `description`, shared by HTML, Open Graph, Twitter/X and JSON-LD without forced truncation ([#81](https://github.com/dieghernan/chulapa/issues/81)).

-   Supply optional video titles, thumbnails, upload dates, descriptions and durations through the video snippets without changing existing playback ([#72](https://github.com/dieghernan/chulapa/issues/72)).

-   Enable a theme header in the `minimal` layout with `show_header: true` while retaining unrestricted content width ([#78](https://github.com/dieghernan/chulapa/issues/78)).

-   Set representative article images with `schema_image`, accepting a URL or list, and avoid using site banners or author avatars as fallback article illustrations ([#72](https://github.com/dieghernan/chulapa/issues/72)).

-   Configure an independent JSON-LD publisher as `Organization` or `Person`, with dedicated name, URL, logo and image settings ([#68](https://github.com/dieghernan/chulapa/issues/68)).

-   Configure robots metadata per page with the `robots` front matter option, preserving `index, follow` by default ([#67](https://github.com/dieghernan/chulapa/issues/67)).
-   New skins:
    -   `listen`
    -   `cyborg`
    -   `darkly`
    -   `flatly`
    -   `materia`
    -   `slate`
    -   `solar`
    -   `butterfly`
    -   `butterfly-dim`
    -   `butterfly-dark`
    -   `yeti`
    -   `united`
    -   `navi`
-   New search with
    [Simple-Jekyll-Search](https://github.com/christian-fei/Simple-Jekyll-Search).
-   New search with [Fuse.js](https://fusejs.io).
-   Results with `lunr` and `fusejs` highlight matched terms like `algolia`.
-   Full support for Markdown in titles and subtitles (previously only HTML
    tagging was supported).
-   New widget Random (`show_random`) and the ability to add labels to Random
    and Related posts with `related_label` and `random_label`.
-   New highlight styles:
    -   `abap`
    -   `algol`
    -   `algol_nu`
    -   `arduino`
    -   `base16`
    -   `coffee`
    -   `cobalt2`
    -   `friendly_grayscale`
    -   `github.dark`
    -   `gruvbox.dark`
    -   `gruvbox`
    -   `igor`
    -   `igorpro`
    -   `inkpot`
    -   `lightbulb`
    -   `lilypond`
    -   `lovelace`
    -   `magritte`
    -   `material`
    -   `molokai`
    -   `monokai.sublime`
    -   `nord.darker`
    -   `nord`
    -   `oksolar.dark`
    -   `oksolar.light`
    -   `one.dark`
    -   `paraiso.dark`
    -   `paraiso.light`
    -   `panda`
    -   `rainbow_dash`
    -   `rrt`
    -   `sas`
    -   `selenized.black`
    -   `selenized.dark`
    -   `selenized.light`
    -   `selenized.white`
    -   `solarized.dark`
    -   `solarized.light`
    -   `stackoverflow.light`
    -   `stackoverflow.dark`
    -   `staroffice`
    -   `stata.dark`
    -   `stata.light`
    -   `tulip`
    -   `xcode`

### Changed

-   Fix missing sections in `cloudtag` and `cloudcategory` when a tag or category is named `demo`.
-   `site.search.lunr_maxwords` deprecated (still working). Use
    `site.search.maxwords` instead.
-   New option `site.search.show_attrib` to hide attribution of engine searches
    (not recommended but provided as a feature).

#### Checklist

-   [x] Set the gem and theme version to 2.1.0.
-   [x] Update the development version in the documentation.
-   [x] Confirm `chulapa-101` tracks the default branch without a pinned tag.
-   [x] Publish the GitHub release and update the latest release label in both version files.
-   [x] Validate the deployed video examples and simulated social previews.
-   [ ] Publish the gem on RubyGems.

## v2.0.1 - 2025-02-26

Hotfix release.

### Changed

-   Issue with `group_by` fixed with a pure Liquid approach (compatible with
    Jekyll 3 & 4). This affects the `related` plugin and `cloudtag` and
    `cloudcategory`. Now `cloudtag2` and `cloudcategory2` approaches are not
    recommended anymore and will redirect to `cloudtag` and `cloudcategory`.
    **Plugin `grouptag.rb` not required anymore**.

## v2.0.0 - 2025-02-24

### Added

-   New versions of `cloudtag` and `cloudcategory` (`cloudtag2` and
    `cloudcategory2`) layouts compatible with Jekyll \>= 4.1.0.
-   New skins:
    -   `focal`
    -   `media`
    -   `electro`
    -   `monotone`
    -   `mickie`
    -   `skeeblu`
    -   `minco`

### Changed

-   Twitter share button renamed to X. Also, the icon has been updated.
-   Share on Mastodon link replaced by Share on Bluesky.
-   Update `towards` skin.

## v1.1.0 - 2023-12-13

### Added

-   Add new "Share on Mastodon" button.
-   Add more comment providers:
    -   Cactus
    -   Cusdis
    -   Welcomments
-   New skins:
    -   `gitdev`
    -   `gitdev-dark`
    -   `towards`
-   New `related` component.
-   Add link to headings via JS.
-   Implement `show_sidetoc`.
-   Added support for
    [microformats2](http://microformats.org/wiki/microformats2).

### Changed

-   Improve font loading on skins.
-   Improve Universal skin.
-   Remove Clipboard.js dependency. Chulapa now uses a custom script.
-   Font Awesome Icons now present transitions on hover.
-   YouTube videos are lazy-deferred by default.
-   Improvements on pagination.
-   Several adjustments on skins.

## v1.0.1 - 2022-11-25

This release updated the gem dependencies for compatibility with other Jekyll versions.

## v1.0.0 - 2022-11-24

Public release with a Gem

## v1.0.0-beta.1 - 2020-07-28

Pre-release - first stable beta of the software

### Added

-   First stable beta - Software is public

## \### Changed

## \### Removed

## \### Fixed
