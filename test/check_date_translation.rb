require "jekyll"
require "tmpdir"
require "fileutils"

# English and unsupported languages keep the formatted case; supported
# languages use their own capitalization for weekday and month names.
root = File.expand_path("..", __dir__)
cases = {
  ["Monday, 20, March 2015", "en"] => "Monday, 20, March 2015",
  ["20 Feb 2015", "en"] => "20 Feb 2015",
  ["November 28, 2026", nil] => "November 28, 2026",
  ["November 28, 2026", "pt-BR"] => "November 28, 2026",
  ["Monday, 20, March 2015", "es"] => "lunes, 20, marzo 2015",
  ["Sunday, 01, August 2021", "fr-FR"] => "dimanche, 01, août 2021",
  ["Wednesday, 03, June 2020", "it"] => "mercoledì, 03, giugno 2020",
  ["Monday, 20, March 2015", "de"] => "Montag, 20, März 2015",
  ["Saturday, 25, December 2021", "de-DE"] => "Samstag, 25, Dezember 2021",
  ["20 Mar 2015", "de"] => "20 Mär 2015",
  ["01 Jun 2020", "de"] => "01 Jun 2020",
  ["20 Feb 2015", "es"] => "20 feb 2015"
}
Dir.mktmpdir("chulapa-date-translation-") do |source|
  FileUtils.cp_r(File.join(root, "_includes"), source)
  cases.each_with_index do |((date, lang), _), index|
    lang_arg = lang ? %( lang="#{lang}") : ""
    File.write(File.join(source, "case#{index}.html"), %(---\n---\n{% include snippets/datetranslate.html date="#{date}"#{lang_arg} %}))
  end
  config = Jekyll.configuration("source" => source, "destination" => File.join(source, "_site"), "quiet" => true, "theme" => nil)
  Jekyll::Site.new(config).process
  cases.each_with_index do |((date, lang), expected), index|
    actual = File.read(File.join(source, "_site/case#{index}.html")).strip
    raise "#{date.inspect} (#{lang.inspect}): expected #{expected.inspect}, got #{actual.inspect}" unless actual == expected
  end
end
puts "Date translation checks passed (#{cases.size} cases)."
