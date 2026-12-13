require "jekyll"
require "jekyll-include-cache"
require "tmpdir"
require "fileutils"
require "nokogiri"

# Heading permalinks are generated with Liquid (#234). TOCs must be built from
# the original content, headings without an ID or with `no_anchor` are skipped,
# and a heading without an ID must not reuse the previous heading's link.
root = File.expand_path("..", __dir__)
body = <<~MARKDOWN
  ## First "quoted" `code`

  ### Sub <em>emph</em>

  ## Skipped
  {:.no_anchor}

  <h2>No id</h2>

  <h2 id="quotes">Using "strict" &amp; quotes</h2>

  <h2 id="custom" aria-label="Custom label">Shown text</h2>

  ```html
  <h2 id="inside-code">x</h2>
  ```
MARKDOWN
Dir.mktmpdir("chulapa-heading-anchors-") do |source|
  %w[_layouts _includes].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
  %w[default landingpage].each do |layout|
    front = {"layout" => layout, "title" => "Anchors", "show_toc" => true, "show_sidetoc" => true}
    File.write(File.join(source, "#{layout}.md"), front.to_yaml + "---\n" + body)
  end
  config = Jekyll.configuration("source" => source, "destination" => File.join(source, "_site"), "url" => "https://example.com", "baseurl" => "", "quiet" => true, "markdown" => "kramdown")
  Jekyll::Site.new(config).process
  %w[default landingpage].each do |layout|
    doc = Nokogiri::HTML(File.read(File.join(config["destination"], "#{layout}.html")))
    main = doc.at_css("#maincontent")
    %w[#toc #sidetoc].each do |toc|
      list = main.at_css(toc)
      raise "#{toc} missing: #{layout}" unless list
      raise "#{toc} copied a permalink: #{layout}" if list.at_css(".chulapa-header-link")
      hrefs = list.css("a").map { |a| a["href"] }
      raise "#{toc} entries: #{layout}, #{hrefs}" unless hrefs == ["#first-quoted-code", "#sub-emph", "#skipped", "#quotes", "#custom"]
    end
    links = main.css(".chulapa-header-link")
    raise "Permalink count: #{layout}, #{links.size}" unless links.size == 4
    labels = main.css("h2[id], h3[id]").to_h { |h| [h["id"], h["aria-label"]] }
    expected = {"first-quoted-code" => "First “quoted” code", "sub-emph" => "Sub emph", "skipped" => nil,
      "quotes" => 'Using "strict" & quotes', "custom" => "Custom label"}
    raise "Heading names: #{layout}, #{labels}" unless labels == expected
    html = File.read(File.join(config["destination"], "#{layout}.html"))
    raise "Heading label not escaped: #{layout}" unless html.include?('aria-label="Using &quot;strict&quot; &amp; quotes"')
    raise "Authored heading label duplicated: #{layout}" unless html.scan(/<h2 id="custom"[^>]*>/).first.scan("aria-label").size == 1
    first = main.at_css("h2#first-quoted-code .chulapa-header-link")
    raise "First permalink href: #{layout}" unless first && first["href"] == "#first-quoted-code"
    raise "Permalink classes: #{layout}" unless first["class"].split == %w[chulapa-header-link ml-2 chulapaDateSocial]
    raise "Permalink name: #{layout}" unless first.at_css(".sr-only").text == "Permalink to First “quoted” code"
    icon = first.at_css("i.fas.fa-link")
    raise "Permalink icon: #{layout}" unless icon && icon["aria-hidden"] == "true"
    raise "Nested heading href: #{layout}" unless main.at_css("h3#sub-emph .chulapa-header-link")["href"] == "#sub-emph"
    raise "no_anchor heading received a permalink: #{layout}" if main.at_css("h2#skipped .chulapa-header-link")
    no_id = main.css("h2").find { |h| h.text.strip == "No id" }
    raise "Heading without ID changed: #{layout}" unless no_id && no_id.inner_html == "No id"
    raise "no_anchor heading changed: #{layout}" unless main.at_css("h2#skipped").inner_html == "Skipped"
    raise "Permalink not attached to heading text: #{layout}" unless main.at_css("h3#sub-emph").inner_html.start_with?("Sub <em>emph</em><a ")
    raise "Code block changed: #{layout}" unless main.at_css("pre").text.include?('<h2 id="inside-code">x</h2>')
  end
end
puts "Heading anchor checks passed (default and landingpage layouts)."
