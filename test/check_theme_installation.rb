# Build the gem at the repository root, then run from test/:
# BUNDLE_GEMFILE=installation/Gemfile bundle exec ruby check_theme_installation.rb
# For Jekyll 3, select BUNDLE_GEMFILE=jekyll3/Gemfile instead.
# Jekyll 3 can otherwise pick up repository layouts instead of installed files.
require "jekyll"
require "jekyll-include-cache"
require "jekyll-sitemap"
require "jekyll-paginate"
require "rubygems/package"
require "rubygems/installer"
require "nokogiri"
require "json"
require "tmpdir"
require "fileutils"

root = File.expand_path("..", __dir__)
version = Gem::Specification.load(File.join(root, "chulapa-jekyll.gemspec")).version
package_path = File.join(root, "chulapa-jekyll-#{version}.gem")
package = Gem::Package.new(package_path)
# Check the built artifact, not only the gemspec's intended selection.
private_roots = %w[planning docs test examples .github .codex .agents vendor node_modules]
leaked = package.spec.files.select do |path|
  private_roots.include?(path.split("/").first) || File.basename(path) == "AGENTS.md"
end
raise "Non-theme files packaged: #{leaked.join(', ')}" unless leaked.empty?
%w[
  _includes/snippets/og-locale.html
  _includes/snippets/page-language.html
  _includes/snippets/canonical-url.html
  _includes/snippets/video-metadata.html
  _includes/components/scripts.html
  assets/atom.xml
  assets/rss.xml
  assets/js/ch_ytdefer/ch_ytdefer.js
  assets/js/chulapa_carousel.js
  assets/js/chulapa_navigation.js
  assets/js/chulapa_navigation.min.js
  assets/js/chulapa_photoswipe.js
  assets/js/chulapa_script.js
  assets/js/chulapa_script.min.js
  assets/js/chulapa_search.js
].each do |path|
  raise "Missing packaged file: #{path}" unless package.spec.files.include?(path)
end
Dir.mktmpdir("chulapa-install-") do |work|
  manifest = JSON.parse(File.read(File.join(root, "_sass/vendor/tophat/source.json")))
  required_tophat = %w[_sass/vendor/tophat/LICENSE _sass/vendor/tophat/source.json]
  manifest.fetch("skins").each_key do |skin|
    required_tophat.concat(%W[
      _sass/vendor/tophat/#{skin}/theme.scss
      _sass/vendor/tophat/#{skin}/_variables.scss
      _sass/vendor/tophat/#{skin}/_styles.scss
      _sass/chulapa/skins/_#{skin}.scss
    ])
  end
  required_tophat.each do |path|
    raise "Missing packaged TopHat source or integration: #{path}" unless package.spec.files.include?(path)
  end
  bootswatch = JSON.parse(File.read(File.join(root, "_sass/vendor/bootswatch/source.json")))
  required_bootswatch = %w[_sass/vendor/bootswatch/LICENSE _sass/vendor/bootswatch/LICENSE-4.5.0 _sass/vendor/bootswatch/source.json]
  bootswatch.fetch("skins").each do |skin, files|
    required_bootswatch.concat(files.keys.map { |name| "_sass/vendor/bootswatch/#{skin}/#{name}" })
  end
  bootswatch.fetch("adaptations").each do |skin|
    required_bootswatch.concat(%W[_sass/chulapa/skins/bootswatch/_#{skin}.scss _sass/chulapa/skins/bootswatch/#{skin}.patch])
  end
  required_bootswatch.each do |path|
    raise "Missing packaged Bootswatch source or integration: #{path}" unless package.spec.files.include?(path)
  end
  gem_home = File.join(work, "gems")
  installed = Gem::Installer.at(package_path, install_dir: gem_home, ignore_dependencies: true, wrappers: false).install
  Gem::Specification.add_spec(installed)
  source = File.join(work, "site")
  FileUtils.mkdir_p(File.join(source, "blog"))
  FileUtils.mkdir_p(File.join(source, "_posts"))
  File.write(File.join(source, "index.md"), "---\nlayout: minimal\nlocale: es-MX\nog_title: Social title\nshow_comments: true\n---\nGem site")
  FileUtils.cp(File.join(root, "docs/blog/index.html"), File.join(source, "blog/index.html"))
  5.times do |n|
    File.write(File.join(source, "_posts/2024-01-0#{n + 1}-post.md"), "---\nlayout: default\ntitle: Post #{n}\ninclude_on_feed: true\n---\nPost content.")
  end
  ["", "/subdir"].each do |baseurl|
    config = Jekyll.configuration("source" => source, "destination" => File.join(work, "output"), "theme" => "chulapa-jekyll", "url" => "https://example.com", "baseurl" => baseurl, "title" => "Installed theme", "paginate" => 2, "paginate_path" => "/blog/page:num/", "plugins" => ["jekyll-include-cache", "jekyll-paginate", "jekyll-sitemap"], "comments" => {"provider" => "cactus", "cactus_shortname" => "installation-fixture"}, "quiet" => true)
    site = Jekyll::Site.new(config)
    raise "Build did not use the installed gem" unless File.realpath(site.theme.root) == File.realpath(installed.full_gem_path)
    site.process
    html = Nokogiri::HTML5.parse(File.read(File.join(config["destination"], "index.html")), max_errors: 100)
    raise "Installed Cactus footer has invalid HTML5: #{html.errors.join("\n")}" unless html.errors.empty?
    raise "Installed Cactus comments are missing" unless html.at_css("footer #comment-section")
    raise "Installed locale snippet failed" unless html.at_css("html")["lang"] == "es-MX"
    raise "Installed social title failed" unless html.at_css('meta[property="og:title"]')["content"] == "Social title"
    raise "Installed theme assets missing" unless File.exist?(File.join(config["destination"], "assets/js/ch_ytdefer/ch_ytdefer.js"))
    sitemap = Nokogiri::XML(File.read(File.join(config["destination"], "sitemap.xml"))).remove_namespaces!
    sitemap_urls = sitemap.css("loc").map(&:text)
    (1..3).each do |n|
      path = n == 1 ? "/blog/" : "/blog/page#{n}/"
      expected = "https://example.com#{baseurl}#{path}"
      doc = Nokogiri::HTML(File.read(File.join(config["destination"], path, "index.html")))
      raise "Paginated canonical: #{n}" unless doc.at_css('link[rel="canonical"]')["href"] == expected
      raise "Paginated OG URL: #{n}" unless doc.at_css('meta[property="og:url"]')["content"] == expected
      raise "Pagination absent from sitemap: #{n}" unless sitemap_urls.include?(expected)
      links = doc.css(".chulapa-pagination a[href]").map { |a| a["href"].strip }
      target = n == 1 ? "#{baseurl}/blog/page2/" : "#{baseurl}/blog/"
      raise "Uncrawlable pagination: #{n}" unless links.include?(target)
      doc.css('script[type="application/ld+json"]').each { |node| JSON.parse(node.text) }
    end
  end
  docs_source = File.join(work, "docs")
  FileUtils.mkdir_p(docs_source)
  Dir.children(File.join(root, "docs")).reject { |name| %w[_site .jekyll-cache .sass-cache vendor].include?(name) }.each do |name|
    FileUtils.cp_r(File.join(root, "docs", name), docs_source)
  end
  docs_config = Jekyll.configuration("config" => File.join(docs_source, "_config.yml"), "source" => docs_source, "destination" => File.join(work, "docs-output"), "remote_theme" => nil, "theme" => "chulapa-jekyll", "quiet" => true)
  docs_config["plugins"] = docs_config["plugins"].reject { |plugin| plugin == "jekyll-remote-theme" }
  Jekyll::Site.new(docs_config).process
  mermaid_path = File.join(docs_config["destination"], "demo/13-mermaid.html")
  raise "Mermaid demo destination missing" unless File.file?(mermaid_path)
  redirect = Nokogiri::HTML(File.read(File.join(docs_config["destination"], "demo/mermaid.html")))
  target = "#{docs_config['url']}#{docs_config['baseurl']}/demo/13-mermaid"
  raise "Mermaid redirect canonical incorrect" unless redirect.at_css('link[rel="canonical"]')&.[]("href") == target
  raise "Mermaid redirect refresh incorrect" unless redirect.at_css('meta[http-equiv="refresh"]')&.[]("content")&.include?(target)
  raise "Mermaid redirect fallback missing" unless redirect.at_css("a")&.[]("href") == target
  docs_page = Nokogiri::HTML(File.read(File.join(docs_config["destination"], "docs/04-layouts.html")))
  series_page = Nokogiri::HTML(File.read(File.join(docs_config["destination"], "docs/14-site-details.html")))
  index = series_page.css(".chulapa-series-index")
  raise "Expected the Site identity and content series" unless index.size == 1 && index.first.at_css('nav[aria-label="Site identity and content"]')
  raise "Current series part is missing" unless index.first.at_css('span[aria-current="page"]')
  controls = index.first.previous_element
  progress = controls.at_css("progress")
  chapter_count = index.first.css("nav li").size
  unless chapter_count > 1 && progress && [progress["value"], progress["max"]] == ["1", chapter_count.to_s]
    raise "Expected progress 1/#{chapter_count} for the site details guide: #{progress}"
  end
  next_chapter = "#{docs_config['baseurl']}/docs/15-create-post"
  raise "Series chapter link is missing" unless index.first.css("a").any? { |link| link["href"] == next_chapter }
  raise "Next must link to Create a post" unless controls.css("a").map { |link| link["href"] } == [next_chapter]
  raise "First part must disable Previous" unless controls.at_css("button[disabled]")&.text&.strip == "Previous"
  clouds_page = Nokogiri::HTML(File.read(File.join(docs_config["destination"], "docs/63-tag-category-clouds.html")))
  series_names = clouds_page.css(".chulapa-series-index nav").map { |nav| nav["aria-label"] }
  raise "Expected both series on the tag and category guide" unless series_names == ["Site identity and content", "Site navigation"]
  raise "Both series must mark their current chapter" unless clouds_page.css('.chulapa-series-index [aria-current="page"]').size == 2
  last_part = Nokogiri::HTML(File.read(File.join(docs_config["destination"], "docs/59-photo-page-tutorial.html")))
  last_controls = last_part.at_css(".chulapa-series-controls")
  raise "Last part must disable Next" unless last_controls.at_css("button[disabled]")&.text&.strip == "Next"
  skin_paths = Dir.glob(File.join(docs_source, "collections/_skins/*.md")).map do |path|
    "/skins/#{File.basename(path, ".md")}"
  end.sort
  baseurl = docs_config.fetch("baseurl")
  skin_paths.each_with_index do |path, position|
    skin_preview = Nokogiri::HTML(File.read(File.join(docs_config["destination"], "#{path.delete_prefix('/')}.html")))
    widgets = skin_preview.css(".chulapa-series")
    raise "Expected one series widget on #{path}" unless widgets.size == 1
    widget = widgets.first
    index = widget.at_css('.chulapa-series-index nav[aria-label="Skin previews"]')
    raise "Missing skin preview index on #{path}" unless index
    chapters = index.css("ol li")
    actual_paths = chapters.map { |chapter| chapter.at_css("a")&.[]("href") }
    expected_paths = skin_paths.map { |skin_path| "#{baseurl}#{skin_path}" }
    expected_paths[position] = nil
    raise "Incorrect chapter list on #{path}" unless actual_paths == expected_paths && chapters[position].at_css('[aria-current="page"]')
    neighbors = [position - 1, position + 1].select { |i| i.between?(0, skin_paths.size - 1) }
    controls = widget.at_css(".chulapa-series-controls")
    raise "Incorrect previous/next on #{path}" unless controls.css("a").map { |link| link["href"] } == neighbors.map { |i| "#{baseurl}#{skin_paths[i]}" }
    raise "Incorrect disabled navigation on #{path}" unless controls.css("button[disabled]").size == 2 - neighbors.size
    progress = controls.at_css("progress")
    raise "Incorrect series progress on #{path}" unless [progress["value"], progress["max"]] == [(position + 1).to_s, skin_paths.size.to_s]
    %w[[data-photoswipe-gallery="masonry"] [data-photoswipe-gallery="carousel"] #video-preview #skin-leaflet-map #spotify-embeds #mermaid-examples .footnotes].each do |selector|
      raise "Missing #{selector} on #{path}" unless skin_preview.at_css(selector)
    end
  end
  videos = docs_page.css('[itemscope][itemtype="https://schema.org/VideoObject"]')
  raise "Documentation videos missing" unless videos.size == 5
  videos.each do |video|
    %w[name thumbnailUrl uploadDate description duration].each do |property|
      raise "Documentation video missing #{property}" unless video.at_css("[itemprop='#{property}']")
    end
  end
  raise "Documentation CSS missing" if Dir.glob(File.join(docs_config["destination"], "assets/**/*.css")).empty?
end
puts "Installed gem, pagination and documentation checks passed."
