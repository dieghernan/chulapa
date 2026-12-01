---
layout: null
---
{%- comment -%}
  Legacy global store for search pages that copied the fusejs adapter. The theme
  now loads /assets/search.json, the same documents, on first use.
{%- endcomment -%}
{%- if site.search.provider == "fusejs" -%}
{%- assign search_maxwords = site.search.fusejs_maxwords | default: site.search.maxwords | default: 30 -%}
var store = {% include search/documents.json maxwords=search_maxwords %};
{%- endif -%}
