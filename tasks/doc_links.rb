# frozen_string_literal: true

require "kramdown"
require "pathname"
require "uri"

# The relative links in the repository's Markdown that point to a file or a
# heading that isn't there. A link is a Markdown link or image, written inline
# or by reference. It is relative when it has no scheme (+https:+, +mailto:+)
# and doesn't start with +//+, and it points to a file, a heading in a file, or
# both: +b.md+, +#install+, +../b.md#install+. A link to a web address isn't
# checked, since a check can't use the network.
#
# A fragment, the part after +#+, matches a heading of the Markdown file that
# the link points to, with the anchor that GitHub gives the heading: the
# heading's text in lowercase, without any character that isn't a letter, a
# digit, an underscore, a hyphen, or a space, with a hyphen for each space.
# The second heading with the same anchor gets +-1+ after it, the third +-2+,
# and so on. A fragment of a file that isn't Markdown isn't checked, since a
# file of another kind has no headings.
#
# Kramdown reads each page, so a link or a heading inside a code span or an
# indented code block, or in a comment, isn't one. Kramdown doesn't know the
# fenced code blocks of GitHub's Markdown, so +Page+ blanks them out first,
# and keeps their lines, so that each link keeps its line number. The line of
# a link in a table is the line where the table starts.
#
# === Examples
#
#   DocLinks.faults({ "docs/a.md" => "[b](b.md#top)", "docs/b.md" => "# Start" }, -> (path) { false })
#   # => ["docs/a.md:1: the link to b.md#top points to a heading that its page doesn't have."]
class DocLinks
  # A link in a page: the line where it is written, and what it points to,
  # as written.
  class Link < Data.define(:line, :target)
    # A scheme, or two slashes, which a web address and a mail address start
    # with.
    REMOTE = %r{\A(?:[a-z][a-z0-9+.-]*:|//)}i
    private_constant(:REMOTE)

    # Whether the link points into the repository, not to a web address.
    def local?
      !target.match?(REMOTE)
    end

    # The path of the file that the link points to, from the repository's
    # root, when the link is written in the page at +page+. A link with only a
    # fragment points to the page.
    def file_from(page)
      return page if path.empty?

      Pathname.new(File.dirname(page)).join(path).cleanpath.to_s
    end

    # The part after the +#+, as the text that it stands for. It is empty when
    # the link has no fragment.
    def fragment
      URI.decode_uri_component(target.partition("#").last)
    end

    # The part before the +#+, as the text that it stands for.
    private def path
      URI.decode_uri_component(target.partition("#").first)
    end

    # @dynamic line, target
  end

  # A Markdown file's links, and the anchors of its headings.
  class Page
    # A fenced code block of GitHub's Markdown: a line of three or more
    # backticks or tildes, the lines up to a closing line of at least as many
    # of the same character, or up to the end of the page.
    FENCE = /^[ \t]*(?<mark>`{3,}|~{3,})[^\n]*\n.*?(?:^[ \t]*\k<mark>[`~]*[ \t]*$|\z)/m

    # The attribute that holds where an element of each kind points to.
    TARGETS = { a: "href", img: "src" }.freeze

    # What Kramdown typesets for a dash, and what the dash was in the text.
    DASHES = { ndash: "--", mdash: "---" }.freeze

    # A character that GitHub keeps in an anchor, besides a space, which it
    # makes a hyphen.
    DROPPED = /[^\p{L}\p{M}\p{N}\p{Pc}\- ]/
    private_constant(:FENCE, :TARGETS, :DASHES, :DROPPED)

    # The links of the page, in order.
    attr_reader :links

    # Reads +text+, the text of a Markdown file, with LF or CRLF line endings.
    def initialize(text)
      blanked = text.gsub("\r\n", "\n").gsub(FENCE) { |block| "\n" * block.count("\n") }
      located = flatten(Kramdown::Document.new(blanked, auto_ids: false).root)
      @links = located.filter_map { |element, line| link(element, line) }
      @anchors = anchors(located.map(&:first).select { |element| element.type == :header })
    end

    # Whether +fragment+ is one that a link to this page can have: empty, or
    # the anchor of a heading.
    def anchor?(fragment)
      fragment.empty? || @anchors.include?(fragment)
    end

    # The element, and every element inside it, in the order of the page, each
    # with its line. Kramdown counts the lines of a table's cell from the
    # cell, so an element inside a table has the line where the table starts.
    private def flatten(element, table = nil)
      table ||= element.options[:location] if element.type == :table
      [[element, table || element.options[:location]], *element.children.flat_map { |child| flatten(child, table) }]
    end

    # The link that +element+, on +line+, is, or nil when it is no link.
    private def link(element, line)
      attribute = TARGETS[element.type]
      Link.new(line, element.attr[attribute]) if attribute
    end

    # The anchors of +headings+, in order: each one's text as GitHub makes an
    # anchor of it, with a number after it when an earlier heading has it.
    private def anchors(headings)
      # @type var taken: Hash[String, Integer]
      taken = {}
      headings.map do |heading|
        base = slug(text_of(heading))
        anchor = base
        anchor = "#{base}-#{taken[base] += 1}" while taken.key?(anchor)
        taken[anchor] = 0
        anchor
      end
    end

    # The text of +element+ as it shows on the page, with a dash as it was
    # typed.
    private def text_of(element)
      case element.type
      when :text, :codespan then element.value
      when :entity then element.value.char
      when :typographic_sym then DASHES.fetch(element.value, "")
      else element.children.sum("") { |child| text_of(child) }
      end
    end

    # GitHub's anchor for a heading with +text+.
    private def slug(text)
      text.downcase.gsub(DROPPED, "").tr(" ", "-")
    end

    # @dynamic links
  end

  # Reads +pages+, a Hash of the paths of Markdown files, from the
  # repository's root, to their text, and +exist+, which takes the path of a
  # file or folder that isn't one of +pages+ and says whether the repository
  # holds it. It gives one line for each relative link that points to a file
  # that isn't there, or to a heading that isn't there, in the order of the
  # pages and then of the lines.
  def self.faults(pages, exist)
    new(pages.transform_values { |text| Page.new(text) }, exist).faults
  end

  # Takes +pages+, each as a Page, and +exist+, as +faults+ does.
  def initialize(pages, exist)
    @pages = pages
    @exist = exist
  end

  # The faults of every page.
  def faults
    @pages.flat_map { |path, page| page.links.filter_map { |link| fault(path, link) } }
  end

  # The line that says what is wrong with +link+, written in the page at
  # +from+, or nil when nothing is.
  private def fault(from, link)
    return unless link.local?

    file = link.file_from(from)
    page = @pages.fetch(file, nil)
    return reason(from, link, "a file that the repository doesn't hold") unless page || held?(file)

    reason(from, link, "a heading that its page doesn't have") if page && !page.anchor?(link.fragment)
  end

  # Whether the repository holds +file+, a path from its root. A path that
  # leaves the repository isn't held, whatever is at the end of it.
  private def held?(file)
    file.split("/").first != ".." && @exist.call(file)
  end

  # The line for +link+, written in the page at +from+, that points to
  # +problem+.
  private def reason(from, link, problem)
    "#{from}:#{link.line}: the link to #{link.target} points to #{problem}."
  end
end
