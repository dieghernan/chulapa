---
title: Choose a skin
subtitle: Apply a predefined design to your site
tags: [docs, appearance, skins]
show_tags: true
show_related: true
cloudtag_url: /docs/tags
series:
  - id: appearance
    order: 1
---

Use this guide for an already published site. In your repository's **Code** tab,
open `_config.yml` and click the pencil. Edit existing entries and preserve
unrelated settings; do not add a second `chulapa-skin` section.

## Set the skin name

Choose a design from the [skin previews](../skins). Open a preview and use
**Compare skins** to see how the same components look in other skins. Use the
exact lowercase skin name, then change the existing entry, for example:

```yaml
chulapa-skin:
  skin: journal
```

Keep other entries under `chulapa-skin`, including any `vars` overrides. Other
choices include `gitdev`, `lux` and `flatly`. An unknown name prevents the site
from building; selecting a preview in your browser does not save it to your site.

## Publish and check

Use [the publishing checklist](./42-unpublished-changes) to open the updated site.
Check your home page and an article, including the menu on a narrow screen.
Existing color/font overrides can keep parts of the previous appearance; see
[how skins and overrides interact](./26-appearance-precedence) before removing them.
For local preview, restart Jekyll after changing `_config.yml`: these settings
are compiled into CSS during the build. If changes are missing, use
[the publishing checks](./42-unpublished-changes).

For an individual adjustment, use [Change a color](./23-change-color) instead.

## Let visitors switch between light and dark

Available in **2.2.0** and later.
The v2.1.0 gem and pinned remote theme do not include this feature.

In `_config.yml`, keep your existing `chulapa-skin` section for the light
appearance. Add a separate `chulapa-skin-dark` section for the dark appearance.
For example, this complete pair uses matching GitDev skins:

```yaml
chulapa-skin:
  skin: gitdev
  highlight: github
chulapa-skin-dark:
  skin: gitdev-dark
  highlight: github.dark
```

Both sections support `skin`, `highlight`, `vars` and `autothemer` with the
[same precedence rules](./26-appearance-precedence). Each section is independent:
copy shared font or color overrides into both if needed. The dark highlighter
uses `chulapa-skin.highlight` when `chulapa-skin-dark.highlight` is omitted,
then `default` if neither is set. Other settings are independent. An unknown
skin or highlighter name fails the build.

After publishing, the navigation shows an icon for the current mode,
with **Light**, **Dark** and **Auto** choices in a dropdown. This works with
classic, floating and dual navigation, including sites without menu links.
If you set `vars.primary` in either skin, its value also supplies the browser's
address-bar color when that appearance is active, on browsers that support it.
A skin without an explicit `vars.primary` leaves that color to the browser.
The selector preserves custom `theme-color` tags added through the head hook.
Starting in v2.3.0, skin credits are listed in the
[skin gallery](../skins) instead of the site footer.

Light is the initial default. Auto follows the device's color preference and
updates when it changes. The browser remembers the visitor's choice across
pages and tabs. If browser storage is blocked, switching
still works on the current page but the preference cannot be remembered.

Without JavaScript, the site uses `chulapa-skin` and hides the selector. Remove
`chulapa-skin-dark`, or leave all its fields blank, to disable switching.
No additional scripts or styles are loaded when switching is disabled. Existing custom CSS still overrides
both skins; check fixed colors, images, diagrams and embedded comments in both
modes. External widgets do not automatically follow the selector.

The component demo shows a sample selector even when dark mode is disabled.

If your site's security settings block the selector, visitors still see the
light appearance.

If a skin fails to load, the previous appearance stays available, or Light when
opening a page. Your choice is still remembered. Auto continues to follow device
changes, and opening another page retries your chosen appearance.

In **2.2.0**, the bundled skins keep their font imports and can
still switch using fallback fonts when Google Fonts is blocked or unavailable.
Missing or incomplete skin/highlighter CSS keeps the safe fallback above.
Rebuild and publish all theme CSS together when upgrading. Custom replacements
for the generated CSS must keep its completion marker as the last rule;
unverified sheets are not activated. Only Google Fonts import errors are
eligible for recovery; other import errors keep the safe fallback.

The selector toggle in v2.2.0 suppresses its visible keyboard focus outline
and shadow. If your site requires a visible focus indicator on this control,
add a local CSS override or leave switching disabled. See the
[accessibility limits](./48-accessibility-reference#keyboard-navigation).

In v2.3.0, the selector reserves the same space for the Light,
Dark and Auto icons across all skins.
The development version also reserves the selector's space during page load
so the other navigation links stay in place when it appears.
The development version also reduces navigation movement while fonts load
in Butterfly and its variants, Focal, GitDev and GitDev Dark,
Listen, Media, Navi, Towards and the Twitter variants. These skins use a
local fallback with widths closer to their navigation font.

Check a home page and an article, including code blocks, keyboard navigation
and the mobile menu. Select Dark, open another page and reload: the page should
start with the dark appearance. Choose Auto and change your device preference
to check both modes. Local previews need a Jekyll restart after config edits.
