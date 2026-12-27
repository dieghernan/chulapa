---
title: Change a color
subtitle: Override one design value without replacing the skin
tags: [docs, appearance, colors]
show_tags: true
show_related: true
cloudtag_url: /docs/tags
series:
  - id: appearance
    order: 2
---

Use this guide for an already published site. In your repository's **Code** tab,
open `_config.yml` and click the pencil. Edit existing entries and preserve
unrelated settings; do not add a second `chulapa-skin` section.

## Edit the color

Find the existing `vars` mapping under `chulapa-skin`, or add it once if absent.
This example keeps the `journal` skin and changes its main color:

```yaml
chulapa-skin:
  skin: journal
  vars:
    primary: "#285d70"
```

Keep your own skin name if different. Quote values beginning with `#` and retain
other overrides. For a specific component, use its name from the
[variable dictionary](./variable-dictionary), such as `navbar-chulapa-bg-color`.
A main-color change does not necessarily replace every color explicitly assigned
by the skin; [the precedence explanation](./26-appearance-precedence) describes why.

## Publish and check

Use [the publishing checklist](./42-unpublished-changes) to open the updated site.
Check the changed component, text/link contrast and hover/focus states on
your home page and an article. Check them on a narrow screen too; a color can
affect more than one component.
For local preview, restart Jekyll after changing `_config.yml`: these settings
are compiled into CSS during the build. If changes are missing, use
[the publishing checks](./42-unpublished-changes).

The [appearance reference](./03-theming#variables) covers supported value syntax
and calculated values that cannot be changed through `vars`.

## Palette contrast (2.2.0)

The bundled palettes receive small color and YIQ threshold adjustments while
preserving their original primary colors and visual identity. Dark dim skins
retain brighter accents for links and navigation. Some original combinations
remain below 4.5:1; these improvements do not certify every palette as WCAG AA.
Filled buttons retain their original light labels where YIQ adjustments had
changed them to dark text, including hover, focus and active states. Low-contrast
outline labels and borders are adjusted for the skin’s page background;
`Light` and `Dark` variants retain their use on alternate backgrounds.
All eight solid-button variants in the 16 skins authored by dieghernan reach
4.5:1 in normal, hover, focus and active states. Selected fills are darker with
white labels; Listen retains dark labels on bright fills, and <span class="chulapa">Chulapa</span> Success
uses lighter interaction fills. Hootstrap Primary also receives a minimal AA
adjustment. These button-specific changes leave global palette and link accents
unchanged; they do not certify other components or entire skins.
Button corrections apply to unchanged stock colors. Setting a semantic color
through `vars` keeps that variant on the skin’s normal color handling; stock
outline corrections also stop applying if you change the page background.
Autothemer fills palette defaults without importing the Auto skin’s button styles.
No new configuration is required.

### Shared component text

<span class="chulapa">Chulapa</span> chooses the text color of its own components to reach 4.5:1 against
their backgrounds in every skin: the hero header without an image, the landing
page, table headers, the hover and current states of pagination and
previous/next links, and footer text and links. Footer text keeps its softened
tone where it is readable and moves toward black or white only as needed.
In the development version, navbar links, their hover color and the brand also
reach 4.5:1. On mid-tone backgrounds, such as Bootstrap's blue, Litera, United
or Yeti, the navbar text is dark instead of white.
Bootstrap components keep each skin's own contrast settings.

Colors that a skin or your `vars` set explicitly are kept. Cerulean's white hero
text and Skeeblu's hero and footer colors therefore remain below 4.5:1, as do
the navbar links of Cerulean, Mickie, Minty and Skeeblu and Journal's navbar
hover. For the navbar, set `navbar-chulapa-text-color`,
`navbar-chulapa-hover-color` and `navbar-chulapa-brand-color` in `vars`. To fix
the hero or footer on your site, set `hero-chulapa-text-color` or `footer-chulapa-text-color`
and `footer-chulapa-link-color` in `vars`.

Check text contrast on your actual page, particularly when using custom `vars`,
generated palettes, fixed white text, translucent backgrounds or hover/focus
states. Preserving a skin's identity can require accepting a contrast limitation
or choosing different text colors for your site's components.

### Known contrast limitations

These skins come from other authors, and <span class="chulapa">Chulapa</span> keeps their palettes. The
values below, measured in the development version, stay under the 4.5:1 minimum
for normal text:

| Skin | Text on the page background | Filled buttons |
|:---|:---|:---|
| `cerulean` | Links 2.77:1 | Primary 2.77:1, success 2.84:1, warning 3.88:1 |
| `darkly` | Links on hover 2.68:1 | Danger 4.16:1 |
| `litera` | Links 3.71:1 | All six colors, 1.95:1 to 3.96:1 |
| `materia` | Links 3.12:1 | |
| `minty` | Body text 3.54:1, links 2.08:1, on hover 3.01:1 | |
| `pulse` | | Success 2.59:1, info 3.09:1, danger 3.63:1 |
| `solar` | | Info 4.08:1 |
| `united` | Links 3.65:1 | Primary 4.23:1 |
| `universal` | Links 3.99:1, inline code 2.15:1 | Primary 3.99:1, info 3.04:1 |
| `yeti` | Links 3.85:1 | Primary 3.85:1 |

Muted text (`.text-muted`) also stays below 4.5:1 in many skins, down to 2.56:1
in `flatly`. In `deeply`, table rows with a role class, such as
`.table-warning`, put white text on a light fill, at 1.61:1 on the warning row.

To fix page text on your site, set `link-color`, `link-hover-color`,
`body-color` or `text-muted` in `vars`. For example, with `united`:

```yaml
chulapa-skin:
  skin: united
  vars:
    link-color: "#b7410e"
```

### Original Bootswatch skins (2.2.0)

`cerulean`, `litera` and `pulse` retain Bootswatch 4.6.2's original palettes,
typography and component styles. Select one using the existing `chulapa-skin.skin`
setting; no extra configuration is required. Existing `vars` still override skin
variables. These three skins deliberately keep upstream contrast limitations;
they are not included in the AA button adjustments described above. Cerulean's
gradients also need checking across their full area, not just one background color.
See their previews in the [skin catalog]({{ "/skins" | relative_url }}).
