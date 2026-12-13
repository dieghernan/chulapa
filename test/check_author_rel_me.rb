require "jekyll"
require "jekyll-include-cache"
require "fileutils"
require "nokogiri"
require "tmpdir"

# rel="me" declares that a profile represents the same person as the page.
# Author cards declare it only for the site author on the home page; articles
# and guest authors keep their profile links as u-url without it.
def check(condition, message)
  raise message unless condition
end

root = File.expand_path("..", __dir__)
site_author = {
  "name" => "Site Author", "url" => "/about/",
  "links" => [{"url" => "https://social.example/site", "icon" => "fab fa-mastodon", "label" => "Mastodon"},
    {"url" => "site@example.com", "icon" => "far fa-envelope"},
    {"url" => "/cv/", "icon" => "fas fa-file", "label" => "CV"}]
}
guest = {"name" => "Guest", "url" => "https://guest.example/", "links" => [{"url" => "https://social.example/guest", "icon" => "fab fa-mastodon", "label" => "Guest profile"}]}
Dir.mktmpdir("chulapa-rel-me-") do |source|
  %w[_layouts _includes _data].each { |dir| FileUtils.cp_r(File.join(root, dir), source) }
  FileUtils.mkdir_p(File.join(source, "_posts"))
  FileUtils.mkdir_p(File.join(source, "guest-home"))
  pages = {
    "index.html" => {"layout" => "default", "title" => "Home"},
    "landing/index.html" => {"layout" => "landingpage", "title" => "Landing"},
    "guest-home/index.html" => {"layout" => "default", "title" => "Not home", "author" => guest},
    "_posts/2024-01-01-site.md" => {"layout" => "default", "title" => "Site post"},
    "_posts/2024-01-02-guest.md" => {"layout" => "default", "title" => "Guest post", "author" => guest}
  }
  pages.each do |path, data|
    FileUtils.mkdir_p(File.dirname(File.join(source, path)))
    File.write(File.join(source, path), data.merge("show_author" => true).to_yaml + "---\nContent.")
  end
  config = Jekyll.configuration("source" => source, "destination" => File.join(source, "_site"), "url" => "https://example.com",
    "quiet" => true, "title" => "Site", "author" => site_author, "permalink" => "/:title/")
  Dir.chdir(source) { Jekyll::Site.new(config).process }
  card = lambda do |path|
    doc = Nokogiri::HTML(File.read(File.join(config["destination"], path), encoding: "UTF-8"))
    node = doc.at_css(".chulapa-post-author")
    check(node, "Author card missing: #{path}")
    node
  end

  home = card.call("index.html")
  me = home.css('a[rel~="me"]').map { |a| a["href"] }
  check(me == ["https://social.example/site", "/cv/"], "Home rel=me links: #{me}")
  check(home.at_css("a.u-email")["rel"].nil?, "Email link got rel=me")
  check(home.at_css("a.u-url.d-none")["rel"].nil?, "Profile URL got rel=me")

  %w[landing/index.html guest-home/index.html site/index.html guest/index.html].each do |path|
    node = card.call(path)
    check(node.css("[rel~=me]").empty?, "rel=me outside the home page: #{path}")
    check(node.css("a.u-url").any? { |a| a["href"].include?("social.example") }, "Profile links lost u-url: #{path}")
  end
  check(card.call("guest/index.html").at_css(".p-name").text.strip == "Guest", "Guest card name")

  # A home page that shows a guest author does not claim the guest's profiles.
  File.write(File.join(source, "index.html"), {"layout" => "default", "title" => "Home", "show_author" => true, "author" => guest}.to_yaml + "---\nContent.")
  Dir.chdir(source) { Jekyll::Site.new(config).process }
  check(card.call("index.html").css("[rel~=me]").empty?, "Home rel=me for a guest author")
end
puts "Author rel=me passed on Jekyll #{Jekyll::VERSION}."
