# frozen_string_literal: true

require_relative("../test_helper")

# Which files a file loads when it loads: the files that its own `require` and
# `require_relative` statements name, and the files they name in turn. A
# `require` of a file that isn't in the load path (a gem, or the standard
# library) leaves the graph.
class RequireGraph
  # `sources` gives the real path of a path, the facts of a file, whose
  # `loads` lists the statements that load files, and whether a folder holds a
  # name.
  def initialize(load_path, sources)
    @load_path = load_path
    @sources = sources
    @direct = {}
  end

  def loaded_by(path)
    start = @sources.real(path)
    seen = Set[start]
    pending = [start]
    named_by(pending.pop).each { |file| pending << file if seen.add?(file) } until pending.empty?
    seen
  end

  # The files that the statements of the file at `path` name, in their order.
  def named_by(path)
    @direct[path] ||= @sources.facts(path).loads.filter_map { |kind, name| resolve(kind, name, path) }
  end

  private def resolve(kind, name, from)
    file = "#{name.delete_suffix('.rb')}.rb"
    folders = (kind == :require_relative) ? [File.dirname(from)] : @load_path
    candidates = folders.map { |folder| File.expand_path(file, folder) }
    found = candidates.find { |candidate| @sources.named?(candidate) }
    found && @sources.real(found)
  end
end
