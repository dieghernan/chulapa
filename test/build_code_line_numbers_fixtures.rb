# Build code blocks with line numbers and marked lines for
# check_code_line_numbers_browser.js. Usage: ruby build_code_line_numbers_fixtures.rb OUTPUT
require "jekyll"
require "jekyll-include-cache"
require "fileutils"
require "tmpdir"

root = File.expand_path("..", __dir__)
output = File.expand_path(ARGV.fetch(0))
FileUtils.rm_rf(output)
code = "def greet(name):\n    message = f\"Hello, {name}\"\n    print(message)\n    return message\n\ngreet(\"world\")"
body = <<~MD
  ## Fenced

  ```python
  #{code}
  ```

  ## Numbered

  {% highlight python linenos %}
  #{code}
  {% endhighlight %}

  ## Marked

  {% highlight python mark_lines="3 4" %}
  #{code}
  {% endhighlight %}

  ## Numbered and marked

  {% highlight python linenos mark_lines="3 4" %}
  #{code}
  {% endhighlight %}

  | A | B |
  |---|---|
  | 1 | 2 |
MD
# default has its own marked-line color; monokai has none. Kramdown's global
# line_numbers option names the cells .rouge-gutter and .rouge-code.
{
  "default" => [{"highlight" => "default"}, {}],
  "monokai" => [{"highlight" => "monokai", "skin" => "darkly"}, {}],
  "kramdown" => [{"highlight" => "default"}, {"syntax_highlighter_opts" => {"block" => {"line_numbers" => true}}}]
}.each do |name, (skin, kramdown)|
  Dir.mktmpdir("chulapa-code-lines-") do |source|
    %w[_layouts _includes _sass _data assets].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
    File.write(File.join(source, "code.md"), {"layout" => "default", "title" => "Code"}.to_yaml + "---\n" + body)
    config = Jekyll.configuration("source" => source, "destination" => File.join(output, name), "quiet" => true, "baseurl" => "/#{name}",
      "title" => "Site", "chulapa-skin" => skin, "kramdown" => kramdown)
    Jekyll::Site.new(config).process
  end
end
# Jekyll's highlight tag takes mark_lines from Jekyll 4.
File.write(File.join(output, "jekyll-version.txt"), Jekyll::VERSION)
puts "Built code line number fixtures in #{output}."
