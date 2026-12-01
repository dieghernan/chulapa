# Build the archive layout through Jekyll with dated and undated documents.
# Jekyll dates an undated collection document with the build time, which the
# archive must treat as no date.
require "jekyll"
require "jekyll-include-cache"
require "nokogiri"
require "tmpdir"
require "fileutils"
require "yaml"

root = File.expand_path("..", __dir__)
Dir.mktmpdir("chulapa-archive-dates-") do |source|
  %w[_includes _layouts].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
  File.write(File.join(source, "_layouts/default.html"), "<!doctype html><html lang='en'><body>{{ content }}</body></html>")
  FileUtils.mkdir_p(File.join(source, "_entries"))
  {
    "old" => {"title" => "Old", "date" => "2015-02-20"},
    "new" => {"title" => "New", "date" => "2020-12-31"},
    "undated-a" => {"title" => "Undated A"},
    "undated-b" => {"title" => "Undated B"}
  }.each do |name, data|
    File.write(File.join(source, "_entries/#{name}.md"), "#{data.to_yaml}---\nBody.")
  end
  File.write(File.join(source, "dated.html"), "---\nlayout: archive\ninclude_collection: entries\n---\n")
  File.write(File.join(source, "missdates.html"), "---\nlayout: archive\ninclude_collection: entries\ninclude_missdates: true\n---\n")

  config = Jekyll.configuration("source" => source, "destination" => File.join(source, "_site"), "quiet" => true,
    "plugins" => ["jekyll-include-cache"], "theme" => nil, "remote_theme" => nil, "url" => "https://example.com",
    "collections" => {"entries" => {"output" => true}})
  site = Jekyll::Site.new(config)
  site.process
  build_year = site.time.strftime("%Y")
  output = ->(name) { Nokogiri::HTML(File.read(File.join(config["destination"], "#{name}.html"))) }
  titles = ->(node) { node.css(".h-entry .p-name").map { |link| link.text.strip } }

  dated = output.call("dated")
  raise "Undated documents listed without include_missdates: #{titles.call(dated)}" unless titles.call(dated) == %w[New Old]
  raise "Build year group without include_missdates" if dated.at_css("section[id='#{build_year}']")
  raise "NA group without include_missdates" if dated.at_css("section#NA") || dated.at_css("a[href='#NA']")
  dated.css(".h-entry").each do |entry|
    raise "Dated entry lost its date" unless entry.at_css("time.dt-published")
  end

  missdates = output.call("missdates")
  sections = missdates.css("section.chulapa-archive").map { |section| section["id"] }
  raise "Wrong archive groups with include_missdates: #{sections}" unless sections == %w[2020 2015 NA]
  index = missdates.css("#years a").map { |link| [link["href"], link.at_css(".badge").text.strip] }
  raise "Wrong year index: #{index}" unless index == [["#2020", "1"], ["#2015", "1"], ["#NA", "2"]]
  na = missdates.at_css("section#NA")
  raise "Wrong NA entries: #{titles.call(na)}" unless titles.call(na).sort == ["Undated A", "Undated B"]
  raise "Build date shown for undated documents" if na.at_css("time")
  raise "Month heading in NA group" if na.at_css("h3")
  raise "Dated entries changed with include_missdates" unless titles.call(missdates).first(2) == %w[New Old]
end

puts "Archive dates OK"
