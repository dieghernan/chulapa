require "jekyll"
require "jekyll-include-cache"
require "fileutils"
require "tmpdir"
require "nokogiri"
require "json"

root = File.expand_path("..", __dir__)
output = File.expand_path(ARGV.fetch(0))
%w[lunr fusejs minisearch].each do |provider|
  ["", "/project"].each do |baseurl|
    name = "#{baseurl.empty? ? 'root' : 'subdir'}-#{provider}"
    Dir.mktmpdir("chulapa-js-") do |source|
      %w[_layouts _includes _sass assets].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
      FileUtils.cp(File.join(root, "docs/_pages/demo_classicnavbar.html"), source)
      FileUtils.cp(File.join(root, "docs/_pages/demo_searchlunr.html"), source)
      FileUtils.cp(File.join(root, "docs/_pages/demo_searchfusejs.html"), source)
      FileUtils.cp(File.join(root, "docs/_pages/demo_searchminisearch.html"), source)
      FileUtils.cp(File.join(root, "docs/_pages/demo_searchsimple.html"), source)
      FileUtils.cp(File.join(root, "docs/_pages/demo_searchgoogle.html"), source)
      FileUtils.cp(File.join(root, "docs/assets/demo-search.json"), File.join(source, "assets"))
      FileUtils.cp(File.join(root, "docs/assets/demo-simplesearch.json"), File.join(source, "assets"))
      FileUtils.mkdir_p(File.join(source, "_posts"))
      File.write(File.join(source, "preview.svg"), '<svg xmlns="http://www.w3.org/2000/svg" width="300" height="180"><rect width="300" height="180" fill="#285d70"/></svg>')
      12.times do |i|
        word = i.zero? ? "Alpha" : "Gamma"
        tags = i.zero? ? "[uniquetag]" : "[other]"
        content = i.zero? ? "Alpha beta content" : "Other gamma content"
        File.write(File.join(source, "_posts/2024-01-#{format('%02d', i + 1)}-article.md"), "---\nlayout: default\ntitle: #{word} article #{i}\nog_image: /preview.svg\ntags: #{tags}\n---\n#{content} #{i}.")
      end
      File.write(File.join(source, "_layouts/custom-search.html"), "---\nlayout: search\n---\n")
      File.write(File.join(source, "inherited-search.md"), "---\nlayout: custom-search\ntitle: Inherited search\n---\n")
      File.write(File.join(source, "simple-search.html"), "---\nlayout: minimal\ntitle: Simple search\nheader_type: base\nshow_header: true\n---\n<main>{% include search/simplesearch.html %}</main>")
      File.write(File.join(source, "search.md"), "---\nlayout: search\ntitle: Search\n---\n")
      File.write(File.join(source, "multiple-searches.html"), <<~HTML)
        ---
        layout: minimal
        title: Multiple search boxes
        include_on_search: false
        ---
        <main>
          {% include search/local.html %}
          {% include search/local.html %}
        </main>
        <script src="{{ '/assets/js/chulapa_search.js' | relative_url }}"></script>
      HTML
      # Documents that the search index must leave out, and one it must keep as plain text.
      File.write(File.join(source, "hidden.md"), "---\ntitle: Hiddenword page\ninclude_on_search: false\n---\nHiddenword.")
      File.write(File.join(source, "noindex.md"), "---\ntitle: Noindexword page\nrobots: noindex\n---\nNoindexword.")
      File.write(File.join(source, "untitled.md"), "---\nlayout: default\n---\nUntitledword.")
      File.write(File.join(source, "accented.md"), "---\ntitle: Accented página\nsubtitle: '_Búsqueda_ local'\n---\nCafé con leche {{ site.title }} after.")
      # Series members that start with the series navigation, which the index leaves out.
      [1, 2].each do |part|
        File.write(File.join(source, "walk-#{part}.md"), "---\nlayout: default\ntitle: Walk stop #{part}\nseries:\n  - id: walk\n    order: #{part}\n---\n{% include snippets/series-chapters.html %}\n\nThe own text of stop #{part}.")
      end
      File.write(File.join(source, "video.md"), "---\nlayout: default\ntitle: Video\n---\n{% include snippets/youtube.html id='first-video' name='First video' upload_date='2024-01-02' %}\n{% include snippets/youtube.html id='second-video' name='Second video' upload_date='2024-01-03' %}\n\n```ruby\nputs 'hello'\n```\n")
      FileUtils.cp(File.join(root, "docs/_pages/404.md"), source)
      config = Jekyll.configuration("source" => source, "destination" => File.join(output, name), "url" => "http://127.0.0.1:8770", "baseurl" => baseurl, "quiet" => true, "title" => "JavaScript fixture", "plugins" => ["jekyll-include-cache"], "search" => {"provider" => provider}, "series" => {"walk" => {"label" => "Market walk"}}, "navbar" => {"style" => "fab", "brand" => {"title" => "Fixture", "url" => "/video.html"}})
      Dir.chdir(source) { Jekyll::Site.new(config).process }
      search = Nokogiri::HTML(File.read(File.join(output, name, "search.html")))
      content_preload = 'link[rel="preload"][href$="chulapa_script.min.js"], link[rel="preload"][href$="chulapa_script.js"]'
      raise "Search preloads unused theme script" if search.at_css(content_preload)
      inherited = Nokogiri::HTML(File.read(File.join(output, name, "inherited-search.html")))
      raise "Inherited search preloads unused theme script" if inherited.at_css(content_preload)
      scripts = search.css('script[src]').map { |node| node["src"] }
      common = "#{baseurl}/assets/js/chulapa_search.js"
      raise "Shared search script absent or repeated" unless scripts.count(common) == 1
      raise "Search page loads a legacy adapter or store" if scripts.any? { |url| url.match?(%r{-(search|store)(?:\.min)?\.js\z}) }
      box = search.at_css("[data-chulapa-search='#{provider}']")
      raise "Search box missing" unless box && box["data-index"] == "#{baseurl}/assets/search.json" && box["data-integrity"].start_with?("sha384-")
      raise "Search form lacks ?q=" unless box.at_css("form[action='#{baseurl}/search'] input#search[name=q]")
      raise "Search page box is not in page mode" unless box["data-mode"] == "page" && !box.at_css(".chulapa-search-all")
      raise "Search page keeps an import map" if search.at_css("script[type=importmap]")
      not_found = Nokogiri::HTML(File.read(File.join(output, name, "404.html"))).at_css("[data-chulapa-search]")
      raise "404 search box is not inline" unless not_found["data-mode"] == "inline" && not_found.at_css(".chulapa-search-all[hidden] a[href='#{baseurl}/search']")
      index = JSON.parse(File.read(File.join(output, name, "assets/search.json")))
      titles = index.map { |doc| doc["title"] }
      raise "Search index lacks documents: #{titles}" unless titles.include?("Alpha article 0") && titles.include?("Accented página")
      raise "Search index keeps excluded pages: #{titles}" if titles.any? { |title| title.match?(/Hiddenword|Noindexword|\ASearch\z/) } || index.any? { |doc| doc["content"].include?("Untitledword") }
      raise "Search index keeps dates or Liquid" if index.any? { |doc| doc.key?("date") || doc["content"].include?("{{") }
      raise "Search index lists the 404 page" if index.any? { |doc| doc["url"].end_with?("/404.html") }
      raise "Search index URLs are not relative" unless index.all? { |doc| doc["url"].start_with?("#{baseurl}/") }
      accented = index.find { |doc| doc["title"] == "Accented página" }
      raise "Search index fields are not plain text: #{accented}" unless accented["subtitle"] == "Búsqueda local" && accented["content"].start_with?("Café con leche")
      walk = index.find { |doc| doc["title"] == "Walk stop 1" }
      raise "Search index keeps the series navigation: #{walk}" unless walk && walk["content"].strip == "The own text of stop 1." && File.read(File.join(output, name, "walk-1.html")).include?("chulapa-series")
      if %w[lunr fusejs].include?(provider)
        legacy = File.read(File.join(output, name, "assets/js/#{provider}/#{provider}-store.js"))
        raise "Legacy store differs from the index" unless JSON.parse(legacy[/var store = (.*);/m, 1]) == index
      end
      ["demo/classic-navbar.html", "demo/search_lunr.html", "demo/search_fusejs.html", "demo/search_minisearch.html", "demo/search_simple.html", "demo/search_google.html", "404.html"].each do |page|
        document = Nokogiri::HTML(File.read(File.join(output, name, page)))
        if page.start_with?("demo/search_") || page == "404.html"
          icon = page == "404.html" ? "main p.lead > svg" : "header h1 > svg"
          svg = document.at_css("#{icon}.chulapa-icon[aria-hidden=true][width][height]")
          raise "Missing decorative search SVG in #{page}" unless svg&.at_css("path[d]")
        end
        sources = document.css('script[src]').map { |node| node["src"] }
        %w[jquery.slim.min.js bootstrap.min.js chulapa_navigation.min.js].each do |asset|
          raise "Duplicate/missing #{asset} in #{page}" unless sources.count { |url| url.end_with?(asset) } == 1
        end
        if document.at_css("[data-chulapa-search]")
          raise "Missing shared search script in #{page}" unless sources.count(common) == 1
        end
      end
      video = Nokogiri::HTML(File.read(File.join(output, name, "video.html")))
      content_script_url = "#{baseurl}/assets/js/chulapa_script.min.js"
      raise "Theme script missing" unless video.css("script[src='#{content_script_url}']").size == 1
      raise "Video preload does not match the script" unless video.at_css("link[rel='preload'][as='script'][href='#{content_script_url}']")
      raise "No-JavaScript video links missing" unless video.css('noscript a[href^="https://www.youtube.com/watch"]').size == 2
    end
  end
end
puts "Built and checked JavaScript fixtures for the three local engines and both URL prefixes."
