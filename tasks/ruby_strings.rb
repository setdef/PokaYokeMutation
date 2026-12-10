# frozen_string_literal: true

require "prism"

# Collects the text of every string in Ruby source, for the checks that find
# which files a Ruby file names: MarkdownReaders and SignatureReaders.
#
# === Examples
#
#   RubyStrings.in_source(%(File.read("docs/a.md")\n# docs/b.md\n))
#   # => ["docs/a.md"]
class RubyStrings < Prism::Visitor
  # The text of each string in +source+, in order. A comment isn't a string.
  def self.in_source(source)
    strings = new
    Prism.parse(source).value.accept(strings)
    strings.to_a
  end

  # Starts with no strings found.
  def initialize
    super
    @texts = []
  end

  # The texts found.
  def to_a
    @texts
  end

  # Takes the text of a string, or of a literal part of an interpolated one.
  def visit_string_node(node)
    @texts << node.unescaped
    super
  end

  # Takes the text of a command in backquotes.
  def visit_x_string_node(node)
    @texts << node.unescaped
    super
  end

  # Takes the text of an interpolated string, with a +*+ for each
  # interpolation, besides the text of its literal parts.
  def visit_interpolated_string_node(node)
    @texts << pattern(node)
    super
  end

  # Takes the text of an interpolated command, in the same way.
  def visit_interpolated_x_string_node(node)
    @texts << pattern(node)
    super
  end

  # The text of +node+'s parts, with a +*+ for each part that isn't text.
  private def pattern(node)
    node.parts.sum("") { |part| part.is_a?(Prism::StringNode) ? part.unescaped : "*" }
  end
end
