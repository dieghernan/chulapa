# Run from test/: bundle exec ruby check_figure_captions.rb [OUTPUT]
# An image alone in its paragraph, optionally linked, followed by a
# {: .caption} paragraph becomes a figure with a figcaption. Other patterns stay
# as written. With OUTPUT, the built site is kept for
# check_figure_captions_browser.js.
require "jekyll"
require "jekyll-include-cache"
require "fileutils"
require "nokogiri"
require "tmpdir"

def check(condition, message)
  raise message unless condition
end

root = File.expand_path("..", __dir__)
output = ARGV[0] && File.expand_path(ARGV[0])
svg = ->(width, height) { %(<svg xmlns="http://www.w3.org/2000/svg" width="#{width}" height="#{height}"><rect width="#{width}" height="#{height}" fill="#6c8ebf"/></svg>) }
markdown = <<~MD
  Intro paragraph.

  ![Medium image](/img/medium.svg)

  Caption for the medium image, long enough to wrap if it ever got wider than its image.
  {: .caption}

  [![Linked image](/img/medium.svg)](https://example.com/)

  Caption for the linked image.
  {: .caption}

  ![Narrow image](/img/narrow.svg)

  Caption for the narrow image, which keeps a readable width.
  {: .caption}

  ![Wide image](/img/wide.svg)

  Caption for the wide image.
  {: .caption}

  Caption before its image.
  {: .caption}

  ![Classed image](/img/medium.svg){: .rounded}

  Caption after a classed image.
  {: .caption}

  Text and ![Inline image](/img/narrow.svg) in one paragraph.

  Caption after a shared paragraph.
  {: .caption}
MD
Dir.mktmpdir("chulapa-figure-captions-") do |source|
  %w[_layouts _includes _sass _data assets].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
  FileUtils.mkdir_p(File.join(source, "img"))
  {"medium" => [600, 300], "narrow" => [120, 80], "wide" => [2400, 600]}.each do |name, (w, h)|
    File.write(File.join(source, "img", "#{name}.svg"), svg.call(w, h))
  end
  File.write(File.join(source, "captions.md"), {"layout" => "default", "title" => "Captions"}.to_yaml + "---\n" + markdown)
  destination = output || File.join(source, "_site")
  FileUtils.rm_rf(destination) if output
  config = Jekyll.configuration("source" => source, "destination" => destination, "quiet" => true, "title" => "Site")
  Jekyll::Site.new(config).process
  doc = Nokogiri::HTML5(File.read(File.join(destination, "captions.html"), encoding: "UTF-8"))
  content = doc.at_css(".e-content") || doc.at_css("#maincontent")
  figures = content.css("figure.chulapa-figure")
  check(figures.size == 4, "Figures: #{figures.size}")
  expected = [["Medium image", nil, "Caption for the medium image"], ["Linked image", "https://example.com/", "Caption for the linked image."],
    ["Narrow image", nil, "Caption for the narrow image"], ["Wide image", nil, "Caption for the wide image."]]
  figures.zip(expected).each do |figure, (alt, href, caption)|
    check(figure.element_children.map(&:name) == [href ? "a" : "img", "figcaption"], "Figure children: #{figure.to_html}")
    check(figure.at_css("img")["alt"] == alt, "Figure image: #{alt}")
    check(figure.at_css("a")&.[]("href") == href, "Figure link: #{alt}")
    check(figure["class"] == "figure chulapa-figure", "Figure classes: #{alt}")
    check(figure.at_css("img")["class"] == "figure-img img-fluid", "Image classes: #{alt}")
    check(figure.at_css("figcaption.figure-caption.caption").text.start_with?(caption), "Figure caption: #{alt}")
    check(figure.parent.name != "p", "Figure inside a paragraph: #{alt}")
  end
  left = content.css("p.caption").map { |node| node.text.strip }
  check(left == ["Caption before its image.", "Caption after a classed image.", "Caption after a shared paragraph."], "Captions left as written: #{left}")
  check(content.at_css("p > img.rounded"), "Classed image moved")
  check(content.css("p").map(&:text).include?("Intro paragraph."), "Text before the first figure lost")
end
puts "Figure captions passed on Jekyll #{Jekyll::VERSION}."
