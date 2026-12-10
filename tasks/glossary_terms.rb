# frozen_string_literal: true

# The terms that docs/reference/glossary.md defines, each under a heading of
# its own, and the link to each heading from a page.
#
#   GlossaryTerms.new(["Red rabbit"], "terms.md").link("a red rabbit", []) # => "a [red rabbit](terms.md#red-rabbit)"
class GlossaryTerms
  # Words of a term that mean something else in a phrase, as error does in
  # standard error.
  OTHER_SENSES = /standard error/i
  private_constant(:OTHER_SENSES)

  # Reads the headings of the glossary at `path`, which a page links as `link`.
  def self.read(path, link)
    headings = File.foreach(path, chomp: true).filter_map do |line|
      line.delete_prefix("## ") if line.start_with?("## ")
    end
    new(headings, link)
  end

  # Takes the headings, each a term, and a term in code font written as code,
  # and the glossary's path from the page that links it.
  def initialize(headings, link)
    @links = headings.to_h { |heading| [heading.delete("`"), "#{link}##{anchor(heading)}"] }
    @code_terms, words = @links.keys.partition { |term| headings.include?("`#{term}`") }
    longest_first = words.sort_by { |term| -term.size }
    forms = longest_first.map { |term| "#{Regexp.escape(term)}(?:e?s)?" }
    @words = /#{OTHER_SENSES}|(?<![\w-])(?:#{forms.join('|')})(?![\w-])/i
  end

  # The terms that the glossary writes in code font, such as `Timeout`, as
  # whole words.
  def code
    /\b#{Regexp.union(@code_terms)}\b/
  end

  # The text with the first use of each term that `linked` doesn't hold yet
  # linked, and the term added to `linked`.
  def link(text, linked)
    text.gsub(@words) do |used|
      term = @links.keys.find { |each| used.match?(/\A#{Regexp.escape(each)}(?:e?s)?\z/i) }
      (term && first_use?(term, linked)) ? "[#{used}](#{@links[term]})" : used
    end
  end

  # The literal in code font, linked when it is the first use of a term that
  # the glossary writes in code font.
  def link_code(literal, linked)
    return "`#{literal}`" unless @code_terms.include?(literal) && first_use?(literal, linked)

    "[`#{literal}`](#{@links[literal]})"
  end

  private def first_use?(term, linked)
    return false if linked.include?(term)

    linked << term
    true
  end

  # The anchor that GitHub gives a heading: lowercase, without its
  # punctuation, and with a hyphen for each space.
  private def anchor(heading)
    heading.downcase.gsub(/[^\w\s-]/, "").tr(" ", "-")
  end
end
