# frozen_string_literal: true

require_relative("../fixtures/pym_paths")
require_relative("../test_helper")
require_relative("child_run")
require_relative("locked_gems")
require "rbconfig"

# Runs a program that loads the runtime in a Ruby process of its own, so that
# what it does to the environment, to PokaYokeMutation::Active, and with Ractors leaves
# the test process as it was.
module RuntimeProcess
  # Ruby 4.0 warns when a program starts its first Ractor.
  EXPERIMENTAL = /warning: Ractor( API)? is experimental/
  private_constant(:EXPERIMENTAL)

  # The program that gives a program a fork where the system has none.
  REPLAY_FORK = File.read(File.expand_path("../fixtures/replay_fork/replay_fork.rb", __dir__))
  private_constant(:REPLAY_FORK)

  # The Ruby that runs the programs, which a test class can override.
  def programs_ruby
    RbConfig.ruby
  end

  def run_forking_program(program, environment = {}, **)
    return run_program(program, environment, **) if Process.respond_to?(:fork)

    source = "#{REPLAY_FORK}\n#{program}"
    run_program(source, { REPLAY_FORK_SOURCE: source, **environment }, **)
  end

  def run_program(program, environment = {}, all: false, gems: [], folder: Dir.pwd)
    # Only the gems that the program names reach it, so that it shows what the
    # runtime needs.
    variables = { RUBYLIB: nil, PYM_ACTIVE_RED_RABBIT: nil, **environment }.transform_keys(&:to_s)
    includes = [PymPaths::LIB, *LockedGems.paths(gems)].flat_map { |path| ["-I", path] }
    command = [variables, programs_ruby, *includes, "-e", program]
    ChildRun.popen3(*command, chdir: folder) do |input, output, errors, waiter|
      input.close
      program_output(output, errors, waiter, all)
    end
  end

  def program_output(output, errors, waiter, all)
    lines = errors.read.lines

    assert_predicate(waiter.value, :success?, lines.join)
    [output.read, all ? lines : lines.grep_v(EXPERIMENTAL)]
  end
end
