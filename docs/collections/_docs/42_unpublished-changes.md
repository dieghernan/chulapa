---
title: Find changes missing from your website
subtitle: Check the saved edit, publishing run and public address
tags: [docs, publishing, troubleshooting]
show_tags: true
show_related: true
cloudtag_url: /docs/tags
series:
  - id: maintenance
    order: 2
---

Use this guide when you have edited your site's files but the public website
still shows old content or a new article is missing. Keep the existing setup
while checking the steps below.

## Check the saved edit and branch

In the repository's **Code** tab, open the edited file. Confirm that your change
is saved in a commit, not only in the editor. Check the branch selector: the
starter publishes from `main` or `master`. For another setup, check the publishing
workflow or **Settings > Pages** for its source.

If your edit is on a separate branch or an unmerged pull request, use your
normal review/merge process to place it on the publishing branch. A preview
site and the public website can show different commits.

## Check the publishing run

Open **Actions** and find the publishing run for that commit and branch. Wait
for it to finish. If it fails, open the failed step and read the first relevant
error; do not change unrelated settings to try to fix it.

If the starter has no publishing run, check **Settings > Pages > Build and
deployment** uses **GitHub Actions**. In **Actions**, select **Deploy Chulapa
Jekyll site to Pages**, click **Run workflow**, choose your publishing branch
and confirm with **Run workflow**. Enable workflows first if GitHub asks you to.

For a `_config.yml` syntax error, follow [Fix a YAML configuration error](./43-yaml-errors).
If the log says `cannot load such file -- bigdecimal`, add this line to the
`Gemfile` used by the build, just below the `jekyll` entry:

```ruby
gem "bigdecimal"
```

Liquid 4 needs this gem on Ruby 3.4 and later. Commit the change to your
publishing branch. For a local preview, run `bundle install` before restarting Jekyll.

For missing plugins or theme dependencies, use your
[installation method](./01-install) or the [migration checks](./07-migration#common-migration-problems).

## Check the right website

Open the website address in **Settings > Pages**, then refresh the affected
page. Check that you are visiting the public site rather than GitHub's file
preview or another deployment. For a project site, retain its repository path.
If the build succeeded but publication failed, inspect the deployment step too.

For a local preview, restart Jekyll after changing `_config.yml`. A successful
local build alone does not publish those files to GitHub Pages.

## Check a missing post

Verify the file is in `_posts/` and named `YYYY-MM-DD-title.md`, with a real,
non-future date. Check any explicit `date` or `published: false` in its settings
as well. Normal builds omit future-dated and unpublished posts.

Use [Create a post](./15-create-post) to compare the file structure. Check its
actual public address, including any `permalink`: the Markdown source path is
not the post URL. If the article opens directly but is absent from an index,
check that index's filters and limits in the [layout reference](./04-layouts#index-category).
For a missing photograph, use [the image checks](./17-add-image#publish-and-check).

After correcting the identified problem, commit to the publishing branch,
wait for a successful deployment and verify the changed text or article again.
