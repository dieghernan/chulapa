# Run from test/: bundle exec ruby check_scholar_layouts.rb
# Google Scholar tags follow the visible citation: `default` and custom layouts
# that inherit it emit both, and layouts without the citation emit neither.
require "jekyll"
require "jekyll-include-cache"
require "fileutils"
require "nokogiri"
require "tmpdir"

def check(condition, message)
  raise message unless condition
end

root = File.expand_path("..", __dir__)
Dir.mktmpdir("chulapa-scholar-layouts-") do |source|
  %w[_includes _layouts _data].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
  File.write(File.join(source, "_layouts/article.html"), "---\nlayout: default\n---\n{{ content }}\n")
  File.write(File.join(source, "_layouts/note.html"), "---\nlayout: article\n---\n{{ content }}\n")
  File.write(File.join(source, "_layouts/listing.html"), "---\nlayout: default\nchulapa_microformats_feed: true\n---\n{{ content }}\n")
  scholar = {"citation" => true, "google-scholar" => true, "title" => "Hillshade", "date" => "2024-01-02"}
  pages = {
    "default" => scholar.merge("layout" => "default"),
    "child" => scholar.merge("layout" => "article"),
    "grandchild" => scholar.merge("layout" => "note"),
    "listing" => scholar.merge("layout" => "listing"),
    "landing" => scholar.merge("layout" => "landingpage"),
    "minimal" => scholar.merge("layout" => "minimal"),
    "opt-out" => scholar.merge("layout" => "article", "google-scholar" => false),
    "no-citation" => scholar.merge("layout" => "article", "citation" => false),
    "invalid-citation" => scholar.merge("layout" => "article", "citation" => "yes")
  }
  pages.each { |name, data| File.write(File.join(source, "#{name}.md"), data.to_yaml + "---\nAn article.\n") }
  minimal = scholar.merge("layout" => "minimal").to_yaml + "---\n"
  File.write(File.join(source, "code.md"), minimal + "```html\n<section class=\"post-citation mt-5\"></section>\n```\n")
  File.write(File.join(source, "label.md"), minimal + "<p id=\"chulapa-citation-label\">Just a paragraph</p>\n")
  config = Jekyll.configuration("source" => source, "destination" => File.join(source, "_site"), "url" => "https://example.com",
    "baseurl" => "/project", "quiet" => true, "title" => "Site", "author" => {"name" => "Site Author"})
  Jekyll::Site.new(config).process
  (pages.keys + %w[code label]).each do |name|
    doc = Nokogiri::HTML5(File.read(File.join(config["destination"], "#{name}.html"), encoding: "UTF-8"))
    citation = doc.at_css("section.post-citation")
    tags = doc.css('head meta[name^="citation_"]').to_h { |tag| [tag["name"], tag["content"]] }
    expected = %w[default child grandchild opt-out].include?(name)
    check(!citation.nil? == expected, "Visible citation for #{name}: #{!citation.nil?}")
    if citation
      check(citation.at_css("##{citation['aria-labelledby']}")&.text == "How to cite this post", "Citation name for #{name}")
      check(citation.at_css("details > summary")&.text == "BibTeX", "BibTeX disclosure for #{name}")
    end
    check(tags.any? == (expected && name != "opt-out"), "Scholar tags for #{name}: #{tags.size}")
    next if tags.empty?

    check(tags["citation_title"] == "Hillshade", "Scholar title for #{name}")
    check(tags["citation_author"] == "Site Author", "Scholar author for #{name}")
    check(tags["citation_fulltext_html_url"] == "https://example.com/project/#{name}.html", "Scholar URL for #{name}")
  end
end
puts "Google Scholar follows the visible citation on Jekyll #{Jekyll::VERSION}."
