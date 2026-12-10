# frozen_string_literal: true

require_relative("../test_helper")
require_relative("child_run")
require "prism"
require "rbconfig"
require "tmpdir"
require_relative("../fixtures/pym_paths")

# Runs the programs of a site test, each in a Ruby process of its own, with
# RubyGems off so that it starts in milliseconds, and with the runtime that the
# instrumented file loads in a project. A program that has no red rabbit to make
# active and never names the runtime, as the original and the plain red rabbit
# don't, starts without it where each program has a Ruby, so that the
# instrumented file's output is compared with that of a project that has no
# runtime. Each program is a source and the ID of the red rabbit to make active in
# it, or nil for none, and each result is what the program wrote to standard
# output and to standard error, and its exit status.
#
# Where Ruby has fork, one Ruby loads the runtime and forks a process for each
# program, which loads the program as case.rb, so that the programs of a test
# start one Ruby in place of one each. A fork shares nothing with the other
# forks, as a Ruby of its own doesn't, and runs the program with the red rabbit
# active from before it loads, and with $0 and __FILE__ as Ruby gives a main
# file. What sets a main file apart that a fork can't give: Ruby defines DATA
# only for the main file, so a program with __END__ starts a Ruby of its own;
# an exception that ends a program shows the frame of a loaded file,
# '<top (required)>', with the frames of the fork under it, where a main file
# shows '<main>'; and the program's environment lacks the variable that names
# the active red rabbit, as in a forked red rabbit test.
class SitePrograms
  HITS = File.expand_path("../fixtures/site_hits/site_hits.rb", __dir__)
  FORKS = File.expand_path("../fixtures/site_hits/forks.rb", __dir__)
  # The text that an instrumented program has, since its switches name the
  # runtime.
  RUNTIME = "PokaYokeMutation"
  private_constant(:HITS, :FORKS, :RUNTIME)

  def initialize(forks: Process.respond_to?(:fork))
    @forks = forks
  end

  # The result of each of +programs+, in their order. A program that comes
  # twice runs once.
  def results(programs)
    Dir.mktmpdir do |folder|
      apart, together = programs.uniq.partition { |source, _active| !@forks || Prism.parse(source).data_loc }
      found = forked(folder, together)
      apart.each { |program| found[program] = alone(folder, *program) }
      programs.map { |program| found[program] }
    end
  end

  # The result of a Ruby process that runs +source+ as case.rb in +folder+.
  # With +hits+, the path of a file, the process writes there the IDs of the
  # red rabbits whose hits it recorded as static.
  def alone(folder, source, active = nil, hits: nil)
    File.binwrite(File.join(folder, "case.rb"), source)
    command = command("case.rb", runtime: runtime?(source, active, hits))
    output, errors, status = ChildRun.capture3(environment(active, hits), *command, chdir: folder)
    [output, errors, status.exitstatus]
  end

  # The result of each of +programs+, by program, from the forks of one Ruby.
  private def forked(folder, programs)
    return {} if programs.empty?

    arguments = programs.each_with_index.flat_map do |(source, active), index|
      [written(folder, index, source), active.to_s]
    end
    statuses = forks_statuses(folder, arguments)
    programs.each_with_index.to_h { |program, index| [program, forked_result(folder, index, statuses[index])] }
  end

  private def written(folder, index, source)
    File.binwrite(File.join(folder, "#{index}.rb"), source)
    index.to_s
  end

  private def forks_statuses(folder, arguments)
    statuses, errors, status = ChildRun.capture3(environment(nil, nil), *command(FORKS, *arguments), chdir: folder)
    raise(errors) unless status.success?

    statuses.lines.map { |line| Integer(line, exception: false) }
  end

  private def forked_result(folder, index, status)
    output = File.read(File.join(folder, "#{index}.out"))
    errors = File.read(File.join(folder, "#{index}.err"))
    [output, errors, status]
  end

  # Whether a program has a use for the runtime: it names it, or it has a
  # red rabbit to make active or hits to write.
  private def runtime?(source, active, hits)
    !(active.nil? && hits.nil?) || source.include?(RUNTIME)
  end

  private def command(*arguments, runtime: true)
    loading = runtime ? ["-I", PymPaths::LIB, "-r", HITS] : []
    [RbConfig.ruby, "--disable-gems", *loading, *arguments]
  end

  private def environment(active, hits)
    # Bundler's RUBYOPT would load Bundler, which needs RubyGems. A spawn takes
    # only string keys, which RuboCop's Style/StringHashKeys forbids in a
    # literal.
    variables = { PYM_ACTIVE_RED_RABBIT: active&.to_s, PYM_HITS: hits, RUBYOPT: nil, RUBYLIB: nil }
    variables.transform_keys(&:to_s)
  end
end
