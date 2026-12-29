# frozen_string_literal: true

require "prism"
require "rbs"

# Finds signatures in sig/**/*.rbs that sit on the wrong side of sig/_internal/ for the visibility of
# their constants in lib/**/*.rb.
#
# A caller can rely on a constant only while it is public, and the documentation shows only the
# signatures outside +sig/_internal/+, which RBS also leaves out when it loads the gem. So a constant
# that +private_constant+ makes private, or any constant inside one, is declared only under
# +sig/_internal/+, and a constant of the library declared there is private. A +const_added+ hook
# that calls +private_constant+ makes every constant of its module private, but the ones whose
# symbols it names, so its module's own constants count as made private too. A module or class
# declared there only to hold other declarations, as +module PokaYokeMutation+ holds them, declares nothing of
# its own. Prism reads the +private_constant+ calls and the definitions, and the RBS parser reads the
# declarations, the parsers that the rest of the gate reads those files with.
#
# === Examples
#
#   PrivateConstantDocs.in_sources([["lib/a.rb", lib_source]], [["sig/a.rbs", sig_source]])
#   # => ["sig/a.rbs:3: A::B is private, so its signature belongs under sig/_internal/"]
class PrivateConstantDocs
  # A +const_added+ hook that calls +private_constant+, on the module +scope+, which leaves public the
  # constants in +public_names+.
  class Hook < Data.define(:scope, :public_names)
    # Finds whether a method's body calls +private_constant+, and the symbols that it names.
    class Body < Prism::Visitor
      # @dynamic symbols, hides
      attr_reader :symbols, :hides

      # Starts with no symbol found and no call.
      def initialize
        super
        @symbols = []
        @hides = false
      end

      # Takes a call of +private_constant+.
      def visit_call_node(node)
        @hides ||= node.name == :private_constant
        super
      end

      # Takes a symbol's name.
      def visit_symbol_node(node)
        @symbols << node.unescaped
        super
      end
    end
    private_constant(:Body)

    # The hook that a method definition inside +nesting+ is, or nil: a hook is a
    # +def self.const_added+ whose body calls +private_constant+.
    def self.of(node, nesting)
      return unless node.name == :const_added && node.receiver.is_a?(Prism::SelfNode)

      body = Body.new
      node.body&.accept(body)
      new(scope: nesting.join("::"), public_names: body.symbols) if body.hides
    end

    # The full names among +defined+ that the hook makes private: those of its module's own constants.
    def made_private(defined)
      defined.select do |name|
        own = name.delete_prefix("#{scope}::")
        own != name && !own.include?("::") && !public_names.include?(own)
      end
    end

    # @dynamic scope, public_names
  end
  private_constant(:Hook)

  # A call of +private_constant+ on the module that its receiver names, +scope+, with the constants'
  # symbols as +names+, on the line +line+ of its source.
  class NamedCall < Data.define(:scope, :names, :line)
    # The call as its source writes it, as +A.private_constant(:B)+.
    def to_s
      symbols = names.map { |name| ":#{name}" }
      "#{scope}.private_constant(#{symbols.join(', ')})"
    end

    # @dynamic scope, names, line
  end
  private_constant(:NamedCall)

  # Finds the names that a Ruby source defines, the names that +private_constant+ makes private, and
  # the +const_added+ hooks that make constants private.
  class Names < Prism::Visitor
    # The names in a source: the full names that +private_constant+ makes private, the full names it
    # defines, each with the modules and classes around it, and its hooks.
    def self.in_source(source)
      names = new
      Prism.parse(source).value.accept(names)
      names
    end

    # @dynamic private_names, defined, hooks, named_calls
    attr_reader :private_names, :defined, :hooks, :named_calls

    # Starts with no names found.
    def initialize
      super
      @nesting = []
      @private_names = []
      @defined = []
      @hooks = []
      @named_calls = []
    end

    # Takes a +const_added+ hook that makes constants private.
    def visit_def_node(node)
      hook = Hook.of(node, @nesting)
      @hooks << hook if hook
      super
    end

    # Visits a class with its name added to the nesting.
    def visit_class_node(node)
      within(node) { super }
    end

    # Visits a module with its name added to the nesting.
    def visit_module_node(node)
      within(node) { super }
    end

    # Takes a constant that an assignment defines.
    def visit_constant_write_node(node)
      @defined << [*@nesting, node.name.to_s].join("::")
      super
    end

    # Takes the symbols that a call of +private_constant+ names, on the module around it or on the
    # module that its receiver names, as +A.private_constant(:B)+ does.
    def visit_call_node(node)
      scope = owner(node.receiver) if node.name == :private_constant
      took(node, scope, symbols(node)) if scope
      super
    end

    private def took(node, scope, names)
      made_private(scope, names)
      return unless node.receiver

      @named_calls << NamedCall.new(scope: scope.join("::"), names:, line: node.location.start_line)
    end

    private def within(node)
      @nesting.push(node.constant_path.full_name.delete_prefix("::"))
      @defined << @nesting.join("::")
      yield
    ensure
      @nesting.pop
    end

    private def made_private(scope, names)
      @private_names.concat(names.map { |name| [*scope, name].join("::") })
    end

    private def owner(receiver)
      case receiver
      when nil then @nesting
      when Prism::ConstantReadNode, Prism::ConstantPathNode then [receiver.full_name.delete_prefix("::")]
      end
    end

    private def symbols(node)
      Array(node.arguments&.arguments).filter_map { |name| name.unescaped if name.is_a?(Prism::SymbolNode) }
    end
  end
  private_constant(:Names)

  INTERNAL = "sig/_internal/"
  private_constant(:INTERNAL)

  # One declaration in a signature file: the file's path, the declaration's full name and line, and
  # whether it only holds other declarations.
  class Entry < Data.define(:path, :name, :line, :holder)
    # @dynamic path, name, line, holder
  end
  private_constant(:Entry)

  # One line for each signature on the wrong side of sig/_internal/, for each private constant that
  # no signature there declares, and for each call of +private_constant+ on a module whose hook makes
  # its constants private already, from the sources of lib and of sig, each a pair of a path and its
  # source. Empty when every signature is where its constant's visibility puts it and no such call
  # is left.
  def self.in_sources(lib, sig)
    found = lib.to_h { |path, source| [path, Names.in_source(source)] }
    declared = sig.flat_map { |path, source| declared_in(path, source) }
    misfiled(found.values, declared) + repeated(found)
  end

  # The lines for the signatures on the wrong side of sig/_internal/, and for the private constants
  # that no signature there declares, from the names found in each source and every declaration.
  def self.misfiled(found, declared)
    defined = found.flat_map(&:defined)
    private_names = hidden(found, defined)
    misplaced = declared.filter_map { |entry| misplaced(entry, private_names, defined) }
    misplaced + undeclared(private_names, declared)
  end
  private_class_method(:misfiled)

  # The lines for the calls of +private_constant+ on a module whose hook makes its constants private
  # already, as each file made its constants private before the hook. +found+ holds the names of
  # each source, by its path.
  def self.repeated(found)
    hooked = found.values.flat_map { |names| names.hooks.map(&:scope) }
    found.flat_map do |path, names|
      names.named_calls.filter_map do |call|
        next unless hooked.include?(call.scope)

        "#{path}:#{call.line}: #{call.scope}'s const_added hook makes its constants private already, so remove #{call}."
      end
    end
  end
  private_class_method(:repeated)

  # The full names that the +private_constant+ calls and the hooks of the sources make private, from
  # the names found in each source and the full names that the sources define.
  def self.hidden(found, defined)
    found.flat_map(&:private_names) + found.flat_map(&:hooks).flat_map { |hook| hook.made_private(defined) }
  end
  private_class_method(:hidden)

  # The entry of each declaration in one signature file.
  def self.declared_in(path, source)
    declarations(path, RBS::Parser.parse_signature(source)[2], [])
  end
  private_class_method(:declared_in)

  # The line for a declaration on the wrong side, or nil.
  def self.misplaced(entry, private_names, defined)
    name = entry.name
    hidden = private?(name, private_names)
    internal = entry.path.start_with?(INTERNAL)
    if hidden && !internal
      "#{entry.path}:#{entry.line}: #{name} is private, so its signature belongs under #{INTERNAL}"
    elsif internal && !hidden && !entry.holder && defined.include?(name)
      "#{entry.path}:#{entry.line}: #{name} is public, so its signature belongs outside #{INTERNAL}"
    end
  end
  private_class_method(:misplaced)

  # The lines for the private constants that no signature under sig/_internal/ declares.
  def self.undeclared(private_names, declared)
    inside = declared.filter_map { |entry| entry.name if entry.path.start_with?(INTERNAL) }
    (private_names.uniq - inside).map { |name| "#{name} is private, and no signature under #{INTERNAL} declares it" }
  end
  private_class_method(:undeclared)

  # Whether +private_constant+ makes the name private, or a namespace around it.
  def self.private?(name, private_names)
    parts = name.split("::")
    parts.size.downto(1).any? { |size| private_names.include?(parts.first(size).join("::")) }
  end
  private_class_method(:private?)

  # The entry of each constant, class, and module in +members+, of the file at +path+.
  def self.declarations(path, members, nesting)
    members.flat_map do |member|
      case member
      when RBS::AST::Declarations::Class, RBS::AST::Declarations::Module
        [entry(path, member, nesting), *declarations(path, member.members, [*nesting, member.name.to_s])]
      when RBS::AST::Declarations::Constant
        [entry(path, member, nesting)]
      else
        []
      end
    end
  end
  private_class_method(:declarations)

  # The entry of one declaration of the file at +path+.
  def self.entry(path, declaration, nesting)
    # @type var location: untyped
    location = declaration.location
    members = declaration.is_a?(RBS::AST::Declarations::Constant) ? [nil] : declaration.members
    name = [*nesting, declaration.name.to_s].join("::").delete_prefix("::")
    Entry.new(path:, name:, line: location.start_line, holder: members.all?(RBS::AST::Declarations::Base))
  end
  private_class_method(:entry)
end
