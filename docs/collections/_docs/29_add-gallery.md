---
title: Add a photo gallery
subtitle: Group uploaded photographs in a masonry gallery
tags: [docs, content, media, images, galleries]
show_tags: true
show_related: true
cloudtag_url: /docs/tags
series:
  - id: media
    order: 2
---

Use this guide for an existing post or page that uses a theme layout and can
already display an image. To upload a single photograph first, see
[Add an image](./17-add-image).

**Version requirement:** this filename-order recipe requires v2.2.0 or later.
The v2.1.0 gem and pinned remote theme do not correctly apply `index_sort`
field, so numbered filenames alone do not guarantee this order.
{: .alert .alert-info .p-3 .mx-2 .mb-3}

## Group the photographs

Upload your photographs into `assets/img/gallery/` in your repository. In
`_config.yml`, append this entry to the existing `defaults` list; keep all other
entries. If `defaults` already exists, append only the `- scope` entry below,
not a second `defaults:` key. If the list does not exist, add the complete block:

```yaml
defaults:
  - scope:
      path: "assets/img/gallery"
    values:
      image_col: gallery
```

Use filenames such as `01-coast.jpg` and `02-harbour.jpg` to choose an order.

## Insert the gallery

In the Markdown body of your post or page, add:

{% raw %}
```liquid
{% include_cached snippets/masonry.html internal="gallery" image_alts=site.data.gallery_alts index_sort="basename" index_sort_asc=true %}
```
{% endraw %}

The group name must match `image_col`. These parameters belong in the include
call, not in the settings block at the top of the page.

## Describe the photographs

In the development version, give each photograph that conveys information a
description. Create `_data/gallery_alts.yml` and add one line per photograph,
with its path in your repository, starting with `/` and without the
`baseurl`:

```yaml
/assets/img/gallery/01-coast.jpg: Fishing boats moored along a rocky coast
/assets/img/gallery/02-harbour.jpg: The harbour wall at low tide
```

The include above reads it through `image_alts=site.data.gallery_alts`. A
photograph without a line gets an empty description, and screen readers skip
it, which suits purely decorative images. Earlier versions ignore
`image_alts` and use numbered placeholders; there, use
[image markup with descriptive alternative text](./17-add-image) for
photographs that need individual descriptions.

## Publish and check

Use [the publishing checklist](./42-unpublished-changes) to open
the updated site.

Check that every photograph appears in filename order and that the gallery fits
a narrow screen. If it is empty, check the uploaded folder, `defaults` path and
group name. If your files use a different folder, adapt that path in `defaults`.

To open images in a viewer, follow [Enable PhotoSwipe](./31-photoswipe).
For external image lists, sorting, limits and a runnable specimen, see
[the gallery reference](./04-layouts#masonry-gallery).
