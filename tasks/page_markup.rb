# frozen_string_literal: true

require_relative("glossary_terms")

# The Markdown of a page whose prose is the plain text that `pym` prints, as
# docs/contributors/voice.md asks of a page: what the reader types or reads
# literally in code font, and the first use of each term of the glossary
# linked to its heading. Literal text is `pym` and its commands, a flag, a
# value of KDL such as #null, a word in quotes, a name of an environment
# variable, a file's path or name, a status, and the name of an option that
# holds a dot or a hyphen. The page's headings, code, links, web addresses,
# and HTML comments stay as they are.
#
#   PageMarkup.new(terms, %w[zone.red]).call("pym reads zone.red.") # => "`pym` reads `zone.red`."
class PageMarkup
  FENCE = /\A```/
  KEPT_LINE = /\A(?:\#{1,6} |<!--)/
  KEPT = %r{`[^`]*`|\[[^\]]*\]\([^)]*\)|<!--.*?-->|\bhttps?://[^\s<>]*[^\s<>.,;:!?)]}
  LITERALS = [
    /"[^"\n]+"/,
    /\bpym(?: serve (?:stdio|socket)| (?:verify|init|serve|help))?\b/,
    /(?<![\w-])--no-(?=\s)|(?<![\w-])--(?=[\s.,]|$)|(?<![\w=])=(?:true|false)\b/,
    /(?<![\w-])--?[a-zA-Z](?:[\w.-]*\w)?(?:=[\w.#-]*\w)?/,
    /#-?(?:true|false|null|inf|nan)\b/,
    /\b[A-Z][A-Z0-9]*_[A-Z0-9_]+\b/,
    %r{(?<![\w/])[.!]?[\w.*!-]*/(?:[\w*/!.-]*[\w*/])?|(?<![\w/])[\w.*-]*\.(?:kdl|json|ya?ml|rb|erb|html)\b},
  ].freeze
  PLAIN = %w[n/a and/or].freeze
  private_constant(:FENCE, :KEPT_LINE, :KEPT, :LITERALS, :PLAIN)

  # Takes the glossary's terms, as GlossaryTerms reads them, and the names of
  # the options, which the page writes in code font where they hold a dot or
  # a hyphen.
  def initialize(terms, options)
    @terms = terms
    names = options.grep(/[.-]/)
    @literal = Regexp.union(*LITERALS, terms.code, /(?<![\w.-])#{Regexp.union(names)}(?![\w-])/)
  end

  # The page with its prose marked up.
  def call(page)
    linked = Array(nil)
    fenced = false
    lines = page.lines.map do |line|
      fence = line.match?(FENCE)
      fenced = !fenced if fence
      (fenced || fence || line.match?(KEPT_LINE)) ? line : marked(line, linked)
    end
    lines.join
  end

  # The text between the matches of `pattern`, each given to the block with
  # the match after it, joined again.
  private def between(text, pattern)
    matches = text.scan(pattern).map(&:to_s)
    pieces = text.split(pattern, -1).each_with_index.map { |piece, index| yield(piece, matches[index]) }
    pieces.join
  end

  private def marked(line, linked)
    between(line, KEPT) { |text, kept| "#{prose(text, linked)}#{kept}" }
  end

  # A stretch of plain text, with its literal text in code font and the first
  # use of each term linked.
  private def prose(text, linked)
    between(text, @literal) do |words, literal|
      escaped = words.gsub(/[*<]/) { |mark| "\\#{mark}" }
      "#{@terms.link(escaped, linked)}#{code(literal, linked)}"
    end
  end

  private def code(literal, linked)
    return "" unless literal
    return literal if PLAIN.include?(literal)

    @terms.link_code(literal, linked)
  end
end
