# Run from test/: bundle exec ruby check_series_posts.rb (Jekyll 3 or 4).
require "jekyll"
require "jekyll-include-cache"
require "nokogiri"
require "json"
require "tmpdir"
require "fileutils"

root = File.expand_path("..", __dir__)
Dir.mktmpdir("chulapa-series-posts-") do |source|
  %w[_includes _layouts].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
  FileUtils.mkdir_p(File.join(source, "_posts"))
  FileUtils.mkdir_p(File.join(source, "_includes/custom"))
  FileUtils.cp(File.join(root, "docs/_includes/custom/series-jsonld.html"), File.join(source, "_includes/custom"))
  File.write(File.join(source, "_includes/custom/custom_head.html"), '{% if page.series_page %}{% include custom/series-jsonld.html %}{% endif %}')
  FileUtils.cp(File.join(root, "docs/_pages/tutorials.html"), source)
  series = {
    "guides" => { "label" => '<span class="chulapa"><em>R</em></span> & maps', "part_label" => "Issue", "index_label" => "Issues" },
    "notes" => { "label" => '<div data-editorial="label"><a href="/about/">Notes</a></div>' },
    "pages" => { "label" => "<p>Pages</p>" },
    "solo" => { "label" => "Solo" },
    "missing-order" => { "label" => "Missing order" },
    "image-only" => { "label" => '<img src="/logo.svg" alt="Logo">' }
  }
  fixtures = {
    "first" => [["guides", 0]],
    "middle" => [["guides", 20], ["notes", "-2"], ["notes", -2], ["missing-order", nil], ["guides", 0]],
    "without-widget" => [["guides", 50], ["notes", 3]],
    "solo" => [["solo", 1]],
    "invalid" => [["guides", "1"], ["notes", 1.0], ["solo", nil], ["image-only", 1], ["unknown", 1]]
  }
  fixtures.each do |name, entries|
    memberships = entries.map do |id, order|
      order.nil? ? { "id" => id } : { "id" => id, "order" => order }
    end
    body = name == "without-widget" ? "Content" : "{% include snippets/series-chapters.html %}"
    File.write(File.join(source, "_posts", "2024-01-01-#{name}.md"), "---\nlayout: default\ntitle: #{name}\nseries: #{JSON.generate(memberships)}\n---\n#{body}\n")
  end
  FileUtils.mkdir_p(File.join(source, "_entries"))
  FileUtils.mkdir_p(File.join(source, "_hidden"))
  {
    "index.md" => ["pages", -2, { "title" => "Home" }],
    "feature-notes.md" => ["pages", 2, {}],
    "_entries/entry.md" => ["pages", 2, { "title" => "Entry", "canonical_url" => "/canonical-entry" }],
    "_entries/last.md" => ["pages", 10, { "title" => "Last" }],
    "_entries/preview-chapter.md" => ["guides", 10, { "title" => "Preview chapter", "published" => false }],
    "_posts/2024-01-01-preview-post.md" => ["guides", 30, { "title" => "Preview post", "published" => false }],
    "_entries/future.md" => ["guides", 100, { "title" => "Future", "date" => "2099-01-01" }],
    "_hidden/hidden.md" => ["guides", 100, { "title" => "Hidden" }],
    "unpublished.md" => ["guides", 100, { "title" => "Unpublished", "published" => false }]
  }.each do |path, (id, order, metadata)|
    front_matter = { "layout" => "minimal", "series" => [{ "id" => id, "order" => order }] }.merge(metadata)
    File.write(File.join(source, path), "---\n#{JSON.generate(front_matter)}\n---\n{% include snippets/series-chapters.html %}")
  end
  config = Jekyll.configuration("source" => source, "destination" => File.join(source, "_site"),
    "url" => "https://example.com", "baseurl" => "/preview", "series" => series, "quiet" => true,
    "time" => "2026-11-16", "collections" => { "entries" => { "output" => true }, "hidden" => { "output" => false } },
    "compress_html" => { "blanklines" => true })
  Jekyll::Site.new(config).process
  home = "https://example.com/preview/"
  website = { "@id" => home + "#website" }
  posts = fixtures.keys.to_h do |name|
    doc = Nokogiri::HTML5.parse(File.read(File.join(config["destination"], "2024/01/01/#{name}.html")))
    scripts = doc.css('script[type="application/ld+json"]')
    nodes = scripts.map { |node| JSON.parse(node.text) }
    raise "WebPage must belong to the website" unless nodes.find { |node| node["@type"] == "WebPage" }.fetch("isPartOf") == website
    if name == "middle"
      expected = <<~'JSON'.gsub(/^/, "        ")
        "isPartOf": [
          {
            "@id": "https://example.com/preview/#website"
          },
          {
            "@type": "CreativeWorkSeries",
            "@id": "https://example.com/preview/#series-guides",
            "name": "R \u0026 maps"
          },
          {
            "@type": "CreativeWorkSeries",
            "@id": "https://example.com/preview/#series-notes",
            "name": "Notes"
          }
        ],
      JSON
      raise "Series JSON-LD indentation lost" unless scripts.first.text.include?("\n#{expected}")
    end
    [name, [doc, nodes.find { |node| node["@type"] == "BlogPosting" }.fetch("isPartOf")]]
  end
  guides = { "@type" => "CreativeWorkSeries", "@id" => home + "#series-guides", "name" => "R & maps" }
  notes = { "@type" => "CreativeWorkSeries", "@id" => home + "#series-notes", "name" => "Notes" }
  doc, membership = posts.fetch("middle")
  raise "Wrong article series" unless membership == [website, guides, notes]
  widgets = doc.css(".chulapa-series")
  progress = widgets.map do |widget|
    bar = widget.at_css("progress")
    %w[value max aria-label].map { |attribute| bar[attribute] }
  end
  raise "Wrong series progress: #{progress.inspect}" unless progress == [
    ["2", "3", "R & maps progress, Issue 2 of 3"], ["1", "2", "Notes progress, Part 1 of 2"]
  ]
  first_widget = widgets.first
  raise "Series branding was lost or wrapped in a paragraph" unless first_widget.at_css(".font-weight-bold > div > .chulapa > em")&.text == "R"
  raise "Block HTML was lost from the series label" unless widgets.last.at_css('[data-editorial="label"] > a')&.[]("href") == "/about/"
  raise "Missing repeated membership warning" unless doc.xpath("//comment()").count { |comment| comment.text.include?("is listed more than once on this page") } == 2
  raise "Wrong index label" unless first_widget.at_css("summary").text == "Issues: R & maps"
  raise "Wrong current chapter" unless first_widget.at_css('[aria-current="page"]').text.strip == "middle"
  links = first_widget.css(".chulapa-series-controls a").map { |link| link["href"] }
  raise "Wrong previous and next links" unless links == %w[/preview/2024/01/01/first.html /preview/2024/01/01/without-widget.html]
  raise "Series identity changed between posts" unless posts.fetch("first").last == [website, guides]
  raise "Missing membership without widget" unless posts.fetch("without-widget").last == [website, guides, notes]
  raise "Missing singleton membership" unless posts.fetch("solo").last.last["@id"] == home + "#series-solo"
  raise "Invalid memberships changed the website-only shape" unless posts.fetch("invalid").last == website
  %w[without-widget solo invalid].each do |name|
    raise "Unexpected widget on #{name}" if posts.fetch(name).first.at_css(".chulapa-series")
  end
  homepage = Nokogiri::HTML5.parse(File.read(File.join(config["destination"], "index.html")))
  homepage_nodes = homepage.css('script[type="application/ld+json"]').map { |node| JSON.parse(node.text) }
  pages = { "@type" => "CreativeWorkSeries", "@id" => home + "#series-pages", "name" => "Pages" }
  raise "Home page is missing its series membership" unless homepage_nodes.find { |node| node["@type"] == "WebPage" }.fetch("isPartOf") == [website, pages]
  home_widget = homepage.at_css(".chulapa-series")
  raise "Series label lost its explicit paragraph" unless home_widget.at_css(".font-weight-bold > div > p")&.text == "Pages"
  chapter_links = home_widget.css("ol a").map { |link| [link["href"], link.text] }
  raise "Wrong order or titles for page and collection chapters" unless chapter_links == [
    ["/preview/entries/entry.html", "Entry"], ["/preview/feature-notes.html", "feature notes"], ["/preview/entries/last.html", "Last"]
  ]
  raise "Missing duplicate order warning" unless home_widget.xpath(".//comment()").any? { |comment| comment.text.include?("duplicate order 2") }
  entry_page = Nokogiri::HTML5.parse(File.read(File.join(config["destination"], "entries/entry.html")))
  next_link = entry_page.css(".chulapa-series-controls a").last
  raise "Missing fallback title for the Next link" unless next_link["title"] == "feature notes" && next_link.text.include?("feature notes")

  catalog = Nokogiri::HTML5.parse(File.read(File.join(config["destination"], "tutorials/index.html")))
  catalog_nodes = catalog.css('script[type="application/ld+json"]').map { |node| JSON.parse(node.text) }
  catalog_series = catalog_nodes.find { |node| node["@type"] == "CollectionPage" }.fetch("mainEntity").fetch("itemListElement").map { |entry| entry.fetch("item") }
  raise "Catalog series identities differ from those on the chapters" unless catalog_series.map { |item| item.slice("@id", "name") } == [guides, notes, pages].map { |item| item.slice("@id", "name") }
  raise "Catalog lost block HTML in its series name" unless catalog.at_css('#notes [data-editorial="label"] > a')&.text == "Notes"
  raise "Catalog lost series branding" unless catalog.at_css("#guides .chulapa em")&.text == "R"
  expected_paths = [
    %w[/preview/2024/01/01/first.html /preview/2024/01/01/middle.html /preview/2024/01/01/without-widget.html],
    %w[/preview/2024/01/01/middle.html /preview/2024/01/01/without-widget.html],
    ["/preview/"] + chapter_links.map(&:first)
  ]
  cards = catalog.css(".series-card")
  catalog_url = catalog.at_css('link[rel="canonical"]')["href"]
  card_urls = cards.map { |card| "#{catalog_url}##{card.at_css('.card-title')['id']}" }
  raise "Catalog series URLs do not match the card anchors" unless catalog_series.map { |item| item.fetch("url") } == card_urls
  raise "Catalog navigation differs from widget navigation" unless cards.map { |card| card.css("ol a").map { |a| a["href"] } } == expected_paths
  raise "Start reading points to the wrong chapter" unless cards.map { |card| card.at_css(".card-footer a")["href"] } == expected_paths.map(&:first)
  raise "Catalog lost the fallback title" unless cards.last.css("ol a").map(&:text) == ["Home"] + chapter_links.map(&:last)
  expected_ids = expected_paths.take(2).map { |paths| paths.map { |path| "https://example.com#{path}#article" } }
  expected_ids << [home, home + "canonical-entry", home + "feature-notes.html", home + "entries/last.html"]
  catalog_series.zip(expected_ids).each do |item, ids|
    raise "Catalog series must also be an ItemList" unless item.fetch("@type") == %w[CreativeWorkSeries ItemList]
    chapter_refs = ids.map { |id| { "@id" => id } }
    raise "Catalog JSON-LD chapter membership or canonical identity is wrong" unless item.fetch("hasPart") == chapter_refs
    raise "Catalog chapter list must have ascending order" unless item.fetch("itemListOrder") == "https://schema.org/ItemListOrderAscending"
    raise "Catalog chapter count is wrong" unless item.fetch("numberOfItems") == ids.size
    expected_items = chapter_refs.map.with_index(1) do |reference, position|
      { "@type" => "ListItem", "position" => position, "item" => reference }
    end
    raise "Catalog JSON-LD chapter positions do not match the displayed order" unless item.fetch("itemListElement") == expected_items
  end

  unpublished_paths = %w[entries/preview-chapter.html 2024/01/01/preview-post.html unpublished.html]
  unpublished_paths.each do |path|
    raise "Normal build wrote #{path}" if File.exist?(File.join(config["destination"], path))
  end

  preview_dir = File.join(source, "_preview")
  Jekyll::Site.new(config.merge("destination" => preview_dir, "unpublished" => true)).process
  preview_paths = %w[
    2024/01/01/first.html entries/preview-chapter.html 2024/01/01/middle.html
    2024/01/01/preview-post.html 2024/01/01/without-widget.html unpublished.html
  ].map { |path| "/preview/#{path}" }
  (unpublished_paths + ["2024/01/01/middle.html"]).each do |path|
    preview = Nokogiri::HTML5.parse(File.read(File.join(preview_dir, path)))
    widget = preview.at_css(".chulapa-series")
    current = preview_paths.index("/preview/#{path}")
    expected_links = [preview_paths[current - 1], preview_paths[current + 1]].compact
    links = widget&.css(".chulapa-series-controls a")&.map { |link| link["href"] }
    raise "Wrong preview neighbors for #{path}: #{links.inspect}" unless links == expected_links
    progress = widget.at_css("progress")
    raise "Wrong preview chapter progress for #{path}" unless [progress["value"], progress["max"]] == [(current + 1).to_s, preview_paths.size.to_s]
    raise "Missing current preview chapter for #{path}" unless widget.at_css('[aria-current="page"]')
  end

  preview_catalog = Nokogiri::HTML5.parse(File.read(File.join(preview_dir, "tutorials/index.html")))
  preview_links = preview_catalog.css(".series-card").first.css("ol a").map { |link| link["href"] }
  raise "Wrong chapters in the preview catalog: #{preview_links.inspect}" unless preview_links == preview_paths
  preview_nodes = preview_catalog.css('script[type="application/ld+json"]').map { |node| JSON.parse(node.text) }
  preview_series = preview_nodes.find { |node| node["@type"] == "CollectionPage" }.dig("mainEntity", "itemListElement", 0, "item")
  raise "Wrong preview catalog chapter count" unless preview_series["numberOfItems"] == preview_paths.size
end
puts "Series widget, article memberships and catalog identities passed."
