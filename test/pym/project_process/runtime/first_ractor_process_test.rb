# frozen_string_literal: true

require_relative("../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/projects_ruby")
require_relative("../../../support/runtime_process")

# Checks, in processes of their own, that the runtime starts its collector at
# the project's first Ractor.new and leaves the project's output as it is
# without the runtime: Ruby 4.0's warning that Ractors are experimental, on
# the project's own line, and no extra Ractor in a project that makes none.
# Ruby 4.1 doesn't warn, so the programs run on the projects' Ruby.
class FirstRactorProcessTest < Minitest::Test
  include RuntimeProcess

  parallelize_me!

  # Makes the project's first Ractor, with a hit in it when the runtime is
  # there. Its first line loads the runtime, or does nothing, so both forms
  # put the Ractor on the same line.
  FIRST = <<~RUBY
    %s
    p Ractor.new { defined?(PokaYokeMutation::Active) ? PokaYokeMutation::Active.hit(7) : nil }.value
  RUBY

  # Makes a Ractor in the parent and forks a child that readies a green rabbit
  # test, or does nothing, and then makes its own first Ractor.
  FORKED = <<~RUBY
    %s
    $stdout.sync = true
    Ractor.new { 1 }.value
    pid = fork do
      %s
      p Ractor.new { defined?(PokaYokeMutation::Active) ? PokaYokeMutation::Active.hit(8) : nil }.value
      exit!(0)
    end
    Process.wait(pid)
  RUBY
  private_constant(:FIRST, :FORKED)

  def programs_ruby
    ProjectsRuby.gems.ruby
  end

  def with_and_without(program, *with, run: :run_program)
    [with, with.map { "nil" }].map { |lines| __send__(run, format(program, *lines), {}, all: true) }
  end

  def test_the_projects_first_ractor_prints_what_it_prints_without_the_runtime
    with, without = with_and_without(FIRST, "require 'pym/project_process/runtime'")

    assert_equal(without, with)
  end

  def test_the_projects_first_ractor_prints_ruby_s_warning_on_its_own_line
    _, errors = run_program(format(FIRST, "require 'pym/project_process/runtime'"), {}, all: true)
    warnings = (Gem::Version.new(ProjectsRuby.gems.version) < Gem::Version.new("4.1")) ? 1 : 0

    assert_equal([true] * warnings, errors.map { |line| line.start_with?("-e:2: warning: Ractor API is experimental") })
  end

  def test_a_forked_childs_first_ractor_prints_what_it_prints_without_the_runtime
    lines = [
      "require 'pym/project_process/runtime'",
      "module PokaYokeMutation; ProjectProcess::Runtime.start_green_rabbit_test; end",
    ]
    with, without = with_and_without(FORKED, *lines, run: :run_forking_program)

    assert_equal(without, with)
  end
end
