require "jekyll"
require "jekyll-include-cache"
require "fileutils"
require "nokogiri"
require "tmpdir"

# Kramdown's header_links option starts each heading with an empty link to its
# own id. Headings keep only the theme's permalink, and table of contents
# entries do not nest a link inside their own link.
def check(condition, message)
  raise message unless condition
end

root = File.expand_path("..", __dir__)
markdown = <<~MD
  ## First section

  Text.

  ### Use `code` here

  Text.

  ## Third & last

  Text.
MD
[true, false].each do |header_links|
  Dir.mktmpdir("chulapa-header-links-") do |source|
    %w[_layouts _includes _data].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
    front = {"layout" => "default", "title" => "Page", "show_toc" => true, "show_sidetoc" => true}
    File.write(File.join(source, "page.md"), front.to_yaml + "---\n" + markdown)
    config = Jekyll.configuration("source" => source, "destination" => File.join(source, "_site"), "url" => "https://example.com",
      "quiet" => true, "title" => "Site", "kramdown" => {"header_links" => header_links})
    Dir.chdir(source) { Jekyll::Site.new(config).process }
    doc = Nokogiri::HTML(File.read(File.join(config["destination"], "page.html"), encoding: "UTF-8"))
    headings = doc.css("#maincontent h2, #maincontent h3")
    check(headings.size == 3, "Headings found: #{headings.size}")
    headings.each do |heading|
      links = heading.css("a")
      check(links.size == 1 && links.first["class"].to_s.include?("chulapa-header-link"), "Heading links (header_links=#{header_links}): #{heading.to_html}")
      check(links.first["href"] == "##{heading["id"]}", "Permalink target: #{heading["id"]}")
    end
    check(doc.at_css("#use-code-here")["aria-label"] == "Use code here", "Heading name")
    check(doc.at_css("#use-code-here code"), "Heading code lost")
    {"#sidetoc" => "side", "#toc" => "inline"}.each do |selector, name|
      toc = doc.at_css(selector)
      check(toc, "Missing #{name} TOC")
      entries = toc.css("a[href^='#']").reject { |a| a["href"] == "#" }
      check(entries.map { |a| a["href"] } == %w[#first-section #use-code-here #third--last], "#{name} TOC entries: #{entries.map { |a| a["href"] }}")
      check(toc.css("a a").empty?, "Nested link in #{name} TOC (header_links=#{header_links})")
      check(entries[1].at_css("code"), "#{name} TOC lost heading code")
    end
  end
end
puts "Kramdown header_links passed on Jekyll #{Jekyll::VERSION}."
