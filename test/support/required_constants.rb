# frozen_string_literal: true

require_relative("../test_helper")
require_relative("path_names")
require_relative("real_paths")
require_relative("require_graph")
require_relative("source_facts")

# Which constants a file mentions that none of the files it loads defines. A
# test file that mentions such a constant passes only when another test file,
# run before it, loaded the file that defines the constant.
#
# A constant counts only if some file added to it defines it, so a constant
# from a gem or the standard library is never missing. A mention such as
# `PokaYokeMutation::Configure::Config::OPTIONS` is judged by the longest part of it that a file
# defines, and a name inside a nesting, such as `Configure::Config` in `module PokaYokeMutation`,
# by the constant that the nesting resolves it to.
#
# Each file is read once, and each path is resolved once, because both cost
# time on Windows.
#
# The check reads the source and runs none of it, so it follows only a
# `require` or `require_relative` whose argument is a literal string. A file
# loaded by `Dir.glob`, an interpolated string, or a variable goes unseen,
# and the check reports the constants that file defines as missing though
# the test file runs. Write each `require` with a literal string.
class RequiredConstants
  # The real path of each path, the facts of each file, and whether a folder
  # holds a name, each found once.
  class Sources
    def initialize
      @paths = RealPaths.new
      @names = PathNames.new
      @facts = Hash.new { |known, path| known[path] = SourceFacts.read(path) }
    end

    def real(path)
      @paths.real(path)
    end

    def facts(path)
      @facts[real(path)]
    end

    def named?(path)
      @names.named?(path)
    end
  end
  private_constant(:Sources)

  def initialize(load_path)
    @sources = Sources.new
    @graph = RequireGraph.new(load_path, @sources)
    @definers = Hash.new { |hash, name| hash[name] = Set.new }
  end

  def add(path)
    @sources.facts(path).defined.each { |name| @definers[name] << @sources.real(path) }
  end

  def missing_from(path)
    loaded = @graph.loaded_by(path)
    mentioned = @sources.facts(path).mentioned.to_set { |candidates| resolved(candidates) }
    mentioned.reject { |name| defined_among?(name, loaded) }
  end

  # The full name that a mention resolves to: the innermost scope in which
  # some file defines its first segment, as Ruby looks a name up through the
  # modules around it, or the name as written when no scope does.
  private def resolved(candidates)
    rest = candidates.last.split("::").size - 1
    candidates.find { |name| scope_defines?(name.split("::"), rest) } || candidates.last
  end

  private def scope_defines?(segments, rest)
    @definers.key?(segments.first(segments.size - rest).join("::"))
  end

  private def defined_among?(name, loaded)
    definers = definers_of(name)
    definers.nil? || definers.intersect?(loaded)
  end

  private def definers_of(name)
    parts = name.split("::")
    parts.size.downto(1) do |size|
      prefix = parts.first(size).join("::")
      return @definers[prefix] if @definers.key?(prefix)
    end
    nil
  end
end
