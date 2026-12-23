# Navigation landmarks need readable names, the brand logo must not repeat the
# visible title, and the subscribe page must stay out of the local search index.
require "jekyll"
require "jekyll-include-cache"
require "nokogiri"
require "json"
require "fileutils"
require "tmpdir"

root = File.expand_path("..", __dir__)
Dir.mktmpdir("chulapa-navigation-names-") do |source|
  %w[_layouts _includes _sass _data assets].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
  FileUtils.rm_rf(File.join(source, "assets/css"))
  File.write(File.join(source, "page.md"), "---\nlayout: default\ntitle: Page\n---\nBody\n")
  [nil, "fab", "dual"].product([nil, "", " ", "Brand"]).each do |style, title|
    Dir.mktmpdir("chulapa-navigation-out-") do |output|
      Jekyll::Site.new(Jekyll.configuration(
        "source" => source, "destination" => output, "quiet" => true, "title" => "My \"site\"",
        "search" => {"provider" => "minisearch"},
        "navbar" => {"style" => style, "brand" => {"title" => title, "img" => "/logo.png"}, "nav" => [{"title" => "Home", "url" => "/"}]}
      )).process
      doc = Nokogiri::HTML(File.read(File.join(output, "page.html")))
      name = "#{style.inspect}/#{title.inspect}"
      labels = doc.css("nav[aria-label]").map { |nav| nav["aria-label"] }
      raise "Navigation without a primary landmark: #{name}" unless labels.include?("Primary navigation")
      raise "Machine-like landmark: #{name}: #{labels}" if labels.any? { |label| label.include?("-navigation") }
      raise "Floating menu name: #{name}" if style == "dual" && !labels.include?("Site menu")
      logos = doc.css(".navbar-brand img")
      raise "Brand logo missing: #{name}" if logos.empty?
      expected = title.to_s.strip != "" ? "" : "My \"site\""
      raise "Logo alternative: #{name}: #{logos.map { |logo| logo['alt'] }}" unless logos.all? { |logo| logo["alt"] == expected }
      index = JSON.parse(File.read(File.join(output, "assets/search.json")))
      raise "Page missing from the search index" unless index.any? { |entry| entry["title"] == "Page" }
      raise "Subscribe page in the search index" if index.any? { |entry| entry["url"].include?("subscribe") }
    end
  end
end
puts "Navigation names, brand logo alternatives and subscribe index exclusion passed."
