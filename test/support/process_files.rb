# frozen_string_literal: true

require_relative("../test_helper")
require_relative("path_names")
require_relative("real_paths")
require_relative("require_graph")
require_relative("require_statements")
require "prism"

# The gem's files that a process can load once it has started from a file:
# the files that the file's `require` and `require_relative` statements name,
# those inside a method or a block included, and the files that those name in
# turn. A process loads the code of a command of `pym`, or of a mode of a
# project process, from such a statement when the command or the mode runs.
# A `require` that names no file of the gem, such as one of a gem or of the
# standard library, leaves the set.
class ProcessFiles
  Facts = Data.define(:loads)
  private_constant(:Facts)

  def initialize(lib)
    @real = RealPaths.new
    @names = PathNames.new
    @facts = Hash.new do |known, path|
      known[path] = Facts.new(loads: RequireStatements.named_in(Prism.parse_file(path).value, methods: true))
    end
    @graph = RequireGraph.new([lib], self)
  end

  # The gem's files that the statements of a script at `path`, such as an
  # executable, name, in their order.
  def named_by(path)
    @graph.named_by(path)
  end

  # Every file of the gem that a process started from the file at `path` can
  # load, that file included.
  def reachable(path)
    @graph.loaded_by(path).to_a
  end

  def real(path)
    @real.real(path)
  end

  def named?(path)
    @names.named?(path)
  end

  def facts(path)
    @facts[real(path)]
  end
end
