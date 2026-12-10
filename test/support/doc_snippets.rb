# frozen_string_literal: true

require_relative("../test_helper")

# The Ruby snippets of a page of docs/, so that a test runs what the page
# shows, and a change to the page is a change to what the test runs. A
# snippet is found by the heading of the section that holds it, the way a
# reader finds it, and a snippet that the page marks as wrong with a `# Wrong:`
# comment is told from the ones that are right by that mark. A section that
# doesn't have exactly one snippet of the kind asked for raises, so a page
# that moves or drops a snippet fails the tests that run it.
class DocSnippets
  DOCS = File.expand_path("../../docs", __dir__)
  # A heading, or a fenced block with the language that follows its fence. A
  # match takes a block whole from its fence, so a comment in a block is no
  # heading.
  PARTS = /^```(?<language>\w*)\n(?<code>.*?)^```$|^#+ (?<heading>[^\n]+)$/m
  WRONG = /^\s*# Wrong:/
  private_constant(:DOCS, :PARTS, :WRONG)

  def self.of(page)
    new(File.read(File.join(DOCS, page)))
  end

  def initialize(markdown)
    heading = nil
    @blocks = markdown.scan(PARTS).filter_map do |language, code, title|
      heading = title if title
      [heading, language, code] if code
    end
  end

  # Each fenced block under +heading+, in the page's order, as its language
  # and its code, so that a test can read the commands, the code, and the
  # output that a section of a tutorial shows, in the order a reader meets
  # them. A heading that the page lacks raises.
  def blocks(heading)
    found = @blocks.filter_map { |where, language, code| [language, code] if where == heading }
    raise(ArgumentError, "No blocks under #{heading}.") if found.empty?

    found
  end

  # The one snippet of Ruby under +heading+: a right one, or, with +wrong+,
  # one that the page marks as wrong.
  def ruby(heading, wrong: false)
    found = @blocks.select do |where, language, code|
      where == heading && language == "ruby" && code.match?(WRONG) == wrong
    end
    raise(ArgumentError, "#{found.size} #{wrong ? 'wrong' : 'right'} snippets under #{heading}.") unless found.one?

    found.first.last
  end
end
