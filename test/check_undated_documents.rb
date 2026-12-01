# Build the archive and the document listings through Jekyll with dated and
# undated documents. Jekyll dates an undated collection document with the build
# time, which Chulapa must treat as no date.
require "jekyll"
require "jekyll-include-cache"
require "nokogiri"
require "tmpdir"
require "fileutils"
require "yaml"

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

  config = Jekyll.configuration("source" => source, "destination" => File.join(source, "_site"), "quiet" => true,
    "plugins" => ["jekyll-include-cache"], "theme" => nil, "remote_theme" => nil, "url" => "https://example.com",
    "collections" => {"entries" => {"output" => true}})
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
  index = missdates.css("#years a").map { |link| [link["href"], link.at_css(".badge").text.strip] }
  raise "Wrong year index: #{index}" unless index == [["#2020", "1"], ["#2019", "1"], ["#2015", "1"], ["#NA", "2"]]
  na = missdates.at_css("section#NA")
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
  cards = output.call("cards").css(".card").select { |card| card.at_css(".p-name")&.text.to_s.strip&.start_with?("Undated") }
  raise "Undated cards missing" if cards.empty?
  raise "Undated cards lost their tag footer" unless cards.all? { |card| card.at_css(".chulapa-card-tags") }
end

puts "Undated documents OK: archive, simple list, cards, clouds and related articles"
