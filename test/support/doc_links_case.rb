# frozen_string_literal: true

require_relative("../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../tasks/doc_links")

# What the tests of DocLinks share: a repository of a few pages and files, and
# the lines that DocLinks gives for a link whose file or heading is missing.
class DocLinksCase < Minitest::Test
  parallelize_me!

  FILES = %w[lib/a.rb docs/images docs/images/map.png ../x.md].freeze
  private_constant(:FILES)

  def faults(pages)
    DocLinks.faults(pages, -> (path) { FILES.include?(path) })
  end

  # The pages of the repository, with +text+ as docs/a.md, and +others+ as
  # pairs of a path and a text.
  def page(text, *others)
    [["docs/a.md", text], ["docs/b.md", "# Beta\n"], ["README.md", "# Top\n"], *others].to_h
  end

  def missing_file(link, line = 1, from: "docs/a.md")
    "#{from}:#{line}: the link to #{link} points to a file that the repository doesn't hold."
  end

  def missing_heading(link, line = 1, from: "docs/a.md")
    "#{from}:#{line}: the link to #{link} points to a heading that its page doesn't have."
  end

  # The faults of docs/a.md alone, when it has +text+.
  def only(text, *others)
    faults(page(text, *others)).select { |line| line.start_with?("docs/a.md:") }
  end
end
