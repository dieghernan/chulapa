require "jekyll"
require "jekyll-include-cache"
require "tmpdir"
require "fileutils"
require "nokogiri"

# Layouts wrap each content table in .table-responsive instead of changing the
# table's display (#235), so tables keep their semantics and fill the column.
# Code that shows table markup must stay unchanged.
root = File.expand_path("..", __dir__)
body = <<~MARKDOWN
  | Name | Value |
  | ---- | ----- |
  | a    | 1     |

  <table class="custom"><tr><td>Raw</td></tr></table>

  <div class="table-responsive"><table><tr><td>Wrapped</td></tr></table></div>

  ```html
  <table><tr><td>Code</td></tr></table>
  ```

  {% highlight ruby linenos %}
  puts 1
  {% endhighlight %}
MARKDOWN
Dir.mktmpdir("chulapa-responsive-tables-") do |source|
  %w[_layouts _includes].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
  %w[default landingpage].each do |layout|
    front = {"layout" => layout, "title" => "Tables"}
    File.write(File.join(source, "#{layout}.md"), front.to_yaml + "---\n" + body)
  end
  config = Jekyll.configuration("source" => source, "destination" => File.join(source, "_site"), "url" => "https://example.com", "baseurl" => "", "quiet" => true, "markdown" => "kramdown")
  Jekyll::Site.new(config).process
  %w[default landingpage].each do |layout|
    html = File.read(File.join(config["destination"], "#{layout}.html"))
    main = Nokogiri::HTML(html).at_css("#maincontent") || Nokogiri::HTML(html).at_css("main")
    tables = main.css("table")
    raise "Table count: #{layout}, #{tables.size}" unless tables.size == 4
    tables.each do |table|
      parent = table.parent
      raise "Table not wrapped: #{layout}, #{table.to_html[0, 60]}" unless parent.name == "div" && parent["class"] == "table-responsive"
      raise "Wrapper holds more than the table: #{layout}" unless parent.element_children.to_a == [table]
    end
    raise "Markdown table changed: #{layout}" unless main.at_css(".table-responsive > table > thead th")&.text == "Name"
    raise "Raw table attributes changed: #{layout}" unless main.at_css(".table-responsive > table.custom")
    wrapped = main.css(".table-responsive > table").find { |t| t.text.include?("Wrapped") }&.parent
    raise "Existing wrapper lost: #{layout}" unless wrapped && wrapped.parent["class"] == "table-responsive"
    raise "Line-number table not wrapped: #{layout}" unless main.at_css(".table-responsive > table.rouge-table")
    raise "Line-number code block broken by compression: #{layout}" unless main.at_css("figure.highlight > pre > code .rouge-table td.code pre")&.text == "puts 1\n" && main.at_css("figure.highlight > pre td.gutter pre.lineno")
    code = main.css("pre").map(&:text).join
    raise "Code block changed: #{layout}" unless code.include?("<table><tr><td>Code</td></tr></table>")
  end
end
puts "Responsive table checks passed (default and landingpage layouts)."
