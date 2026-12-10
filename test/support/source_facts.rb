# frozen_string_literal: true

require_relative("../test_helper")
require_relative("constant_names")
require_relative("require_statements")
require "prism"

# What the check of loaded constants needs to know about one Ruby file, from
# one parse of it: the constants it defines, the constants it writes, and the
# files that its top-level `require` and `require_relative` statements name,
# each as the statement's name and the literal that it passes.
class SourceFacts < Data.define(:defined, :mentioned, :loads)
  def self.read(path)
    tree = Prism.parse_file(path).value
    loads = RequireStatements.named_in(tree, methods: false)
    new(defined: ConstantNames.defined_in(tree), mentioned: ConstantNames.mentioned_in(tree), loads:)
  end
end
