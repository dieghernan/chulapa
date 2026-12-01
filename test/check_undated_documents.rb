# Build the archive and the document listings through Jekyll with dated and
# undated documents. Jekyll dates an undated collection document with the build
# time, which Chulapa must treat as no date.
require "jekyll"
require "jekyll-include-cache"
require "nokogiri"
require "tmpdir"
require "fileutils"
require "yaml"
require "json"

root = File.expand_path("..", __dir__)
Dir.mktmpdir("chulapa-undated-") do |source|
  %w[_includes _layouts].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
  File.write(File.join(source, "_layouts/default.html"), "<!doctype html><html lang='en'><body>{{ content }}</body></html>")
  FileUtils.mkdir_p(File.join(source, "_entries"))
  tags = %w[shared common]
  {
    "old" => {"title" => "Old", "date" => "2015-02-20"},
    "new" => {"title" => "New", "date" => "2020-12-31"},
    "undated-a" => {"title" => "Undated A"},
    "undated-b" => {"title" => "Undated B"}
  }.each do |name, data|
    data = data.merge("tags" => tags, "show_tags" => true)
    File.write(File.join(source, "_entries/#{name}.md"), "#{data.to_yaml}---\nBody.")
  end
  File.write(File.join(source, "_entries/host.html"), {"title" => "Host", "date" => "2019-05-02", "tags" => tags}.to_yaml +
    "---\n{% include components/related.html %}")
  File.write(File.join(source, "dated.html"), "---\nlayout: archive\ninclude_collection: entries\n---\n")
  File.write(File.join(source, "missdates.html"), "---\nlayout: archive\ninclude_collection: entries\ninclude_missdates: true\n---\n")
  File.write(File.join(source, "simplelist.html"), "---\nlayout: default\n---\n{% include components/simplelist.html cacheddocs=site.entries %}")
  File.write(File.join(source, "cards.html"), "---\nlayout: indexcategory\ninclude_collection: entries\nindex_items: 100\n---\n")
  File.write(File.join(source, "cloud.html"), "---\nlayout: cloudtag\ninclude_collection: entries\n---\n")

  # Page-level dates (head, header, citation) and feeds, in their own collection.
  File.write(File.join(source, "_layouts/probe.html"), "<!doctype html><html lang='en'><head>{% include head.html %}</head>" \
    "<body>{% include components/breadcrumbdatesocial.html %}{% include components/citation.html %}</body></html>")
  FileUtils.mkdir_p(File.join(source, "_notes"))
  probe = {"layout" => "probe", "og_type" => "article", "show_date" => true, "citation" => true, "include_on_feed" => true}
  {
    "undated" => {"title" => "Undated"},
    "undated-modified" => {"title" => "Undated modified", "last_modified_at" => "2021-06-01"},
    "dated" => {"title" => "Dated", "date" => "2018-01-01", "last_modified_at" => "2022-01-01"},
    "dated-plain" => {"title" => "Dated plain", "date" => "2023-03-03"}
  }.each do |name, data|
    File.write(File.join(source, "_notes/#{name}.md"), "#{probe.merge(data).to_yaml}---\nBody.")
  end
  File.write(File.join(source, "standalone.md"), "#{probe.merge("title" => "Standalone", "last_modified_at" => "2021-06-01").to_yaml}---\nBody.")
  %w[atom.xml rss.xml feed.json subscribe.html].each { |file| FileUtils.cp(File.join(root, "assets", file), source) }

  config = Jekyll.configuration("source" => source, "destination" => File.join(source, "_site"), "quiet" => true,
    "plugins" => ["jekyll-include-cache"], "theme" => nil, "remote_theme" => nil, "url" => "https://example.com",
    "collections" => {"entries" => {"output" => true}, "notes" => {"output" => true}})
  site = Jekyll::Site.new(config)
  site.process
  build_year = site.time.strftime("%Y")
  build_time = site.time.xmlschema
  output = ->(name) { Nokogiri::HTML(File.read(File.join(config["destination"], "#{name}.html"))) }
  titles = ->(node) { node.css(".h-entry .p-name").map { |link| link.text.strip } }

  # Archive.
  dated = output.call("dated")
  raise "Undated documents listed without include_missdates: #{titles.call(dated)}" unless titles.call(dated) == %w[New Host Old]
  raise "Build year group without include_missdates" if dated.at_css("section[id='#{build_year}']")
  raise "NA group without include_missdates" if dated.at_css("section#NA") || dated.at_css("a[href='#NA']")
  dated.css(".h-entry").each do |entry|
    raise "Dated entry lost its date" unless entry.at_css("time.dt-published")
  end

  missdates = output.call("missdates")
  sections = missdates.css("section.chulapa-archive").map { |section| section["id"] }
  raise "Wrong archive groups with include_missdates: #{sections}" unless sections == %w[2020 2019 2015 NA]
  index = missdates.css("#years a").map { |link| [link["href"], link.children.first.text.strip, link.at_css(".badge").text.strip] }
  expected_index = [["#2020", "2020", "1"], ["#2019", "2019", "1"], ["#2015", "2015", "1"], ["#NA", "Undated", "2"]]
  raise "Wrong year index: #{index}" unless index == expected_index
  na = missdates.at_css("section#NA")
  raise "Undated group heading: #{na.at_css("h2").text}" unless na.at_css("h2").text.strip == "Undated"
  raise "Wrong NA entries: #{titles.call(na)}" unless titles.call(na).sort == ["Undated A", "Undated B"]
  raise "Build date shown for undated documents" if na.at_css("time")
  raise "Month heading in NA group" if na.at_css("h3")
  raise "Dated entries changed with include_missdates" unless titles.call(missdates).first(3) == %w[New Host Old]

  # Listings keep undated documents but show no date for them.
  # Match entries by title: card excerpts can quote other entries' text.
  {"simplelist" => [".h-entry", ".p-name"], "cards" => [".h-entry", ".p-name"], "cloud" => [".h-entry", ".p-name"],
   "entries/host" => [".chulapa-related", ".card-title"]}.each do |name, (selector, title)|
    html = output.call(name)
    raise "Build date shown in #{name}" if html.css("time").any? { |time| time["datetime"] == build_time }
    entries = html.css(selector)
    entry_title = ->(entry) { entry.at_css(title)&.text.to_s.strip }
    undated = entries.select { |entry| entry_title.call(entry).start_with?("Undated") }
    raise "Undated documents missing from #{name}" if undated.empty?
    raise "Undated document shows a date in #{name}" if undated.any? { |entry| entry.at_css("time") }
    dated_entries = entries.select { |entry| %w[Old New].include?(entry_title.call(entry)) }
    raise "Dated documents lost their date in #{name}" if dated_entries.empty? || dated_entries.any? { |entry| !entry.at_css("time") }
  end

  # Clouds and related cards list undated documents last, not first.
  cloud_sections = output.call("cloud").css("section.chulapa-cloud, section[id]").select { |section| section.at_css(".h-entry") }
  raise "Cloud sections missing" if cloud_sections.empty?
  cloud_sections.each do |section|
    order = section.css(".h-entry .p-name").map { |link| link.text.strip }
    raise "Cloud order: #{order}" unless order.first(3) == %w[New Host Old] && order.drop(3).sort == ["Undated A", "Undated B"]
  end
  related = output.call("entries/host").css(".chulapa-related .card-title").map { |title| title.text.strip }
  raise "Related order: #{related}" unless related.first(2) == %w[New Old] && related[2].start_with?("Undated")
  cards = output.call("cards").css(".card").select { |card| card.at_css(".p-name")&.text.to_s.strip&.start_with?("Undated") }
  raise "Undated cards missing" if cards.empty?
  raise "Undated cards lost their tag footer" unless cards.all? { |card| card.at_css(".chulapa-card-tags") }

  # Head metadata, header date and citation.
  page_dates = lambda do |name|
    html = output.call(name)
    jsonld = html.css('script[type="application/ld+json"]').map(&:text).join
    {
      html: html,
      published_meta: html.at_css('meta[property="article:published_time"]')&.[]("content"),
      json_published: jsonld[/"datePublished":\s*"([^"]+)"/, 1],
      header: html.css(".chulapaDateSocial time").map { |time| [time["class"].to_s.split.first, time["datetime"][0, 10]] },
      citation: html.at_css(".citation-text")&.text.to_s.gsub(/\s+/, " "),
      citation_key: html.at_css(".post-citation .nl")&.text
    }
  end
  undated = page_dates.call("notes/undated")
  raise "Build time in article:published_time" if undated[:published_meta]
  raise "Build time in JSON-LD datePublished" if undated[:json_published]
  raise "Header shows a date for an undated document: #{undated[:header]}" if undated[:html].at_css(".chulapaDateSocial")
  raise "Citation lacks n.d.: #{undated[:citation]}" unless undated[:citation].include?("(n.d.")
  raise "Citation key uses the build date: #{undated[:citation_key]}" unless undated[:citation_key] == "post-undated"
  raise "Build time leaked into an undated page" if undated[:html].to_html.include?(build_time)

  modified = page_dates.call("notes/undated-modified")
  raise "Undated page with last_modified_at: #{modified[:header]}" unless modified[:header] == [["dt-updated", "2021-06-01"]]
  raise "Build time in modified undated head" if modified[:published_meta] || modified[:json_published]

  dated_page = page_dates.call("notes/dated")
  raise "Dated page header changed: #{dated_page[:header]}" unless dated_page[:header] == [["dt-updated", "2022-01-01"], ["dt-published", "2018-01-01"]]
  raise "Dated page lost head dates" unless dated_page[:published_meta]&.start_with?("2018-01-01") && dated_page[:json_published]&.start_with?("2018-01-01")
  raise "Dated citation changed: #{dated_page[:citation]}" unless dated_page[:citation].include?("(2018, January 1)") && dated_page[:citation_key] == "post20180101-dated"

  standalone = page_dates.call("standalone")
  raise "Standalone page without date shows a header date" if standalone[:html].at_css(".chulapaDateSocial")

  # Feeds: an undated document joins only with last_modified_at, which is its date.
  expected_feed = ["Dated plain", "Undated modified", "Dated"]
  dest = config["destination"]
  json = JSON.parse(File.read(File.join(dest, "feed.json")))
  raise "JSON Feed entries: #{json["items"].map { |item| item["title"] }}" unless json["items"].map { |item| item["title"] } == expected_feed
  json_undated = json["items"][1]
  raise "JSON Feed date_published for undated entry" if json_undated.key?("date_published")
  raise "JSON Feed date_modified for undated entry" unless json_undated["date_modified"].start_with?("2021-06-01")
  atom = Nokogiri::XML(File.read(File.join(dest, "atom.xml"))) { |options| options.strict }
  atom.remove_namespaces!
  raise "Atom entries: #{atom.css("entry > title").map(&:text)}" unless atom.css("entry > title").map(&:text) == expected_feed
  atom_undated = atom.css("entry")[1]
  raise "Atom published for undated entry" if atom_undated.at_css("published")
  raise "Atom updated for undated entry" unless atom_undated.at_css("updated").text.start_with?("2021-06-01")
  raise "Atom dated entry lost published" unless atom.css("entry")[0].at_css("published")
  rss = Nokogiri::XML(File.read(File.join(dest, "rss.xml"))) { |options| options.strict }
  rss.remove_namespaces!
  raise "RSS entries: #{rss.css("item > title").map(&:text)}" unless rss.css("item > title").map(&:text) == expected_feed
  raise "RSS pubDate for undated entry" unless rss.css("item")[1].at_css("pubDate").text.include?("01 Jun 2021")
  raise "RSS channel pubDate" unless rss.at_css("channel > pubDate").text.include?("03 Mar 2023")
  subscribe = Nokogiri::HTML(File.read(File.join(dest, "subscribe/index.html")))
  raise "Subscribe dates: #{subscribe.css("li time").map(&:text)}" unless subscribe.css("li time").map(&:text) == %w[2023-03-03 2021-06-01 2018-01-01]
  %w[feed.json atom.xml rss.xml subscribe/index.html].each do |file|
    raise "Build time leaked into #{file}" if File.read(File.join(dest, file)).include?(build_time)
  end
end

puts "Undated documents OK: archive, listings, head metadata, header date, citation and feeds"
