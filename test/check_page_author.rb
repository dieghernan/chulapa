# Run from test/: bundle exec ruby check_page_author.rb
# A page's own author is the documented `author` map. A plain string, an empty
# map or a map with only a location falls back to the site author, so the card,
# head, JSON-LD, Microformats, feeds and citations name the same person.
# Bibliographic names stay under `citation.author`.
require "jekyll"
require "jekyll-include-cache"
require "fileutils"
require "json"
require "nokogiri"
require "tmpdir"

def check(condition, message)
  raise message unless condition
end

root = File.expand_path("..", __dir__)
Dir.mktmpdir("chulapa-page-author-") do |source|
  %w[_includes _layouts _data].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
  %w[atom.xml feed.json rss.xml].each { |name| FileUtils.cp(File.join(root, "assets", name), source) }
  FileUtils.mkdir_p(File.join(source, "_posts"))
  base = {"layout" => "default", "show_author" => true, "citation" => true, "google-scholar" => true, "include_on_feed" => true}
  posts = {
    "scalar" => {"author" => "Scalar Name"},
    "empty" => {"author" => {}},
    "place" => {"author" => {"location" => "Usera, Madrid"}},
    "map" => {"author" => {"name" => "Guest Author", "url" => "https://guest.example/"}},
    "override" => {"author" => {"name" => "Guest Author"}, "citation" => {"author" => "Bibliographic Name"}}
  }
  posts.each_with_index do |(name, data), index|
    File.write(File.join(source, "_posts/2024-01-0#{index + 1}-#{name}.md"), base.merge("title" => name).merge(data).to_yaml + "---\nContent.\n")
  end
  site_author = {"name" => "Site Author", "url" => "/about/", "location" => "Site Town", "links" => [{"url" => "https://x.com/site_author", "label" => "X"}]}
  config = Jekyll.configuration("source" => source, "destination" => File.join(source, "_site"), "url" => "https://example.com",
    "quiet" => true, "title" => "Site", "permalink" => "/:title/", "author" => site_author)
  Jekyll::Site.new(config).process
  atom = Nokogiri::XML(File.read(File.join(config["destination"], "atom.xml"))).remove_namespaces!
  rss = Nokogiri::XML(File.read(File.join(config["destination"], "rss.xml"))).remove_namespaces!
  feed = JSON.parse(File.read(File.join(config["destination"], "feed.json")))
  posts.each_key do |name|
    guest = %w[map override].include?(name)
    expected = guest ? "Guest Author" : "Site Author"
    doc = Nokogiri::HTML5(File.read(File.join(config["destination"], name, "index.html"), encoding: "UTF-8"))
    structured_data = doc.css('script[type="application/ld+json"]').map { |node| JSON.parse(node.text) }
    article = structured_data.find { |item| %w[BlogPosting Article].include?(item["@type"]) }
    author_id = article&.dig("author", "@id")
    found = {
      "card" => doc.at_css(".chulapa-post-author .p-name")&.text&.strip,
      "microformats" => doc.at_css(".h-entry .p-author .p-name")&.text&.strip,
      "meta" => doc.at_css('head meta[name="author"]')["content"],
      "jsonld" => structured_data.find { |item| item["@id"] == author_id }&.dig("name"),
      "atom" => atom.xpath("//entry[title='#{name}']/author/name").text,
      "rss" => rss.xpath("//item[title='#{name}']/creator").text,
      "feed" => feed["items"].find { |item| item["title"] == name }&.dig("authors", 0, "name")
    }
    found.each { |where, value| check(value == expected, "#{name} #{where}: #{value.inspect}, expected #{expected}") }
    place = doc.at_css(".chulapa-post-author .p-region")&.text&.strip
    check(place == {"place" => "Usera, Madrid", "scalar" => "Site Town", "empty" => "Site Town"}[name], "#{name} card location: #{place.inspect}")
    creator = doc.at_css('head meta[name="twitter:creator"]')&.[]("content")
    check(creator == (guest ? nil : "@site_author"), "#{name} Twitter creator: #{creator.inspect}")
    cited = name == "override" ? "Bibliographic Name" : expected
    check(doc.at_css('head meta[name="citation_author"]')["content"] == cited, "#{name} Scholar author")
    check(doc.at_css("section.post-citation .citation-text").text.include?(cited), "#{name} visible citation")
    check(doc.at_css("section.post-citation details").text.include?("author = {#{cited}}"), "#{name} BibTeX author")
  end

  owner_config = config.merge("author" => {}, "github" => {"owner_name" => "Repository Owner"})
  Jekyll::Site.new(owner_config).process
  doc = Nokogiri::HTML5(File.read(File.join(owner_config["destination"], "scalar", "index.html"), encoding: "UTF-8"))
  check(doc.at_css(".chulapa-post-author .p-name").text.strip == "Repository Owner", "GitHub owner byline fallback")
  check(doc.at_css('head meta[name="citation_author"]')["content"] == "Repository Owner", "GitHub owner citation fallback")
end
puts "Page authors agree across the card, head, JSON-LD, Microformats, feeds and citations on Jekyll #{Jekyll::VERSION}."
