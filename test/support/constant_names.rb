# frozen_string_literal: true

require_relative("../test_helper")
require "prism"

# The names of the constants that a parsed file defines, each written in full
# from the top level (`PokaYokeMutation::Configure::Config::OPTIONS`), and the names it writes.
module ConstantNames
  # Collects the constants that a file defines with `module`, `class`, or an
  # assignment, each named by the modules and classes around it.
  class Definitions < Prism::Visitor
    attr_reader :names

    def initialize
      super
      @nesting = []
      @names = []
    end

    def visit_class_node(node)
      nest(node)
    end

    def visit_module_node(node)
      nest(node)
    end

    def visit_constant_write_node(node)
      @names << qualified([node.name.to_s])
      super
    end

    private def nest(node)
      segments = node.constant_path.full_name.delete_prefix("::").split("::")
      @names << qualified(segments)
      @nesting.concat(segments)
      visit_child_nodes(node)
      @nesting.pop(segments.size)
    end

    private def qualified(segments)
      (@nesting + segments).join("::")
    end
  end

  # Collects the constants that a file writes. Each mention is the list of
  # full names that Ruby could resolve it to, innermost scope first and the
  # name as written last: `CLI::Flags` in `module PokaYokeMutation` gives
  # `["PokaYokeMutation::CLI::Flags", "CLI::Flags"]`, and `::CLI::Flags` gives only
  # `["CLI::Flags"]`.
  class Mentions < Prism::Visitor
    attr_reader :names

    def initialize
      super
      @nesting = []
      @names = []
    end

    def visit_class_node(node)
      # The name and the superclass are read in the scope around the class.
      node.constant_path.accept(self)
      node.superclass&.accept(self)
      nest(node)
    end

    def visit_module_node(node)
      node.constant_path.accept(self)
      nest(node)
    end

    def visit_constant_path_node(node)
      name = node.full_name
      @names << (name.start_with?("::") ? [name.delete_prefix("::")] : scoped(name))
    rescue Prism::ConstantPathNode::DynamicPartsInConstantPathError
      # `object::Name` names the constant through a value, so only what
      # the value holds is a constant to read.
      super
    end

    def visit_constant_read_node(node)
      @names << scoped(node.name.to_s)
    end

    private def nest(node)
      segments = node.constant_path.full_name.delete_prefix("::").split("::")
      @nesting.concat(segments)
      node.body&.accept(self)
      @nesting.pop(segments.size)
    end

    private def scoped(name)
      @nesting.size.downto(0).map { |size| [*@nesting.first(size), name].join("::") }
    end
  end

  def self.defined_in(tree)
    walk(Definitions.new, tree)
  end

  def self.mentioned_in(tree)
    walk(Mentions.new, tree)
  end

  def self.walk(visitor, tree)
    tree.accept(visitor)
    visitor.names
  end
  private_class_method(:walk)
end
