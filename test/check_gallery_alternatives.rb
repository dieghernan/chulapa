require "jekyll"
require "jekyll-include-cache"
require "fileutils"
require "nokogiri"
require "tmpdir"

# Masonry galleries and carousels take alternative text from an image_alts map
# keyed by external URL or internal site-relative path, and carousels take an
# accessible name from label. Unmapped images get an empty alternative.
def check(condition, message)
  raise message unless condition
end

root = File.expand_path("..", __dir__)
Dir.mktmpdir("chulapa-gallery-alt-") do |source|
  %w[_includes _layouts _data].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
  FileUtils.mkdir_p(File.join(source, "images"))
  3.times { |i| File.write(File.join(source, "images/#{i}.svg"), %(<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"/>)) }
  external = "https://img.example/a.jpg, https://img.example/b.jpg"
  alts = {
    "/images/0.svg" => "A \"quoted\" <harbour> & boats",
    "/images/2.svg" => "  Dunes at dusk  ",
    "https://img.example/a.jpg" => "Coastline"
  }
  body = <<~LIQUID
    <section id="masonry">{% include_cached snippets/masonry.html internal="gallery" image_alts=page.gallery_alts index_sort="basename" index_sort_asc=true photoswipe=true %}</section>
    <section id="masonry-plain">{% include_cached snippets/masonry.html internal="gallery" index_sort="basename" index_sort_asc=true %}</section>
    <section id="masonry-other">{% include_cached snippets/masonry.html internal="gallery" image_alts=page.other_alts index_sort="basename" index_sort_asc=true %}</section>
    <section id="external">{% include_cached snippets/masonry.html external="#{external}" image_alts=page.gallery_alts %}</section>
    <section id="carousel">{% include_cached snippets/carousel.html internal="gallery" image_alts=page.gallery_alts label="Harbour photos" index_sort="basename" index_sort_asc=true photoswipe=true interval=0 %}</section>
    <section id="carousel-default">{% include_cached snippets/carousel.html external="#{external}" image_alts="not a map" interval=0 %}</section>
  LIQUID
  front = { "layout" => "default", "title" => "Galleries", "gallery_alts" => alts, "other_alts" => { "/images/1.svg" => "Other map" } }
  File.write(File.join(source, "gallery.md"), front.to_yaml + "---\n" + body)
  config = Jekyll.configuration(
    "source" => source, "destination" => File.join(source, "_site"), "url" => "https://example.com",
    "quiet" => true, "plugins" => ["jekyll-include-cache"],
    "chulapa-skin" => { "skin" => "chulapa" },
    "defaults" => [{ "scope" => { "path" => "images" }, "values" => { "image_col" => "gallery" } }]
  )
  Dir.chdir(source) { Jekyll::Site.new(config).process }
  doc = Nokogiri::HTML5(File.read(File.join(source, "_site/gallery.html"), encoding: "UTF-8"))
  html = File.read(File.join(source, "_site/gallery.html"), encoding: "UTF-8")
  alt = ->(id) { doc.css("##{id} img").map { |img| img["alt"] } }

  check(!html.match?(/(?:Masonry|Carousel) Item #/), "Numbered placeholder alternatives remain")
  check(doc.css("img:not([alt])").empty?, "An image lost its alt attribute")
  mapped = ['A "quoted" <harbour> & boats', "", "Dunes at dusk"]
  check(alt.call("masonry") == mapped, "Internal masonry alternatives: #{alt.call('masonry')}")
  check(html.include?('alt="A &quot;quoted&quot; &lt;harbour&gt; &amp; boats"'), "Alternative text not escaped")
  check(doc.css("#masonry a").map { |a| a["aria-label"] } ==
    ['View image 1: A "quoted" <harbour> & boats', "View image 2", "View image 3: Dunes at dusk"], "PhotoSwipe link names")
  check(alt.call("masonry-plain") == ["", "", ""], "Galleries without image_alts must use empty alternatives")
  check(alt.call("masonry-other") == ["", "Other map", ""], "Cached gallery reused another image_alts map")
  check(alt.call("external") == ["Coastline", ""], "External masonry alternatives: #{alt.call('external')}")

  carousel = doc.at_css("#carousel .carousel")
  check(carousel["aria-label"] == "Harbour photos" && carousel["role"] == "region", "Carousel label")
  check(alt.call("carousel") == mapped, "Carousel alternatives: #{alt.call('carousel')}")
  check(doc.css("#carousel .carousel-item").map { |item| item["aria-label"] } == ["Image 1 of 3", "Image 2 of 3", "Image 3 of 3"], "Slide names changed")
  default = doc.at_css("#carousel-default .carousel")
  check(default["aria-label"] == "Images", "Default carousel label")
  check(alt.call("carousel-default") == ["", ""], "A non-map image_alts must be ignored")
end
puts "Gallery alternatives and carousel labels passed on Jekyll #{Jekyll::VERSION}."
