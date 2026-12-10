# frozen_string_literal: true

require_relative("../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/runtime_process")

# Checks PokaYokeMutation::Active in processes of their own: as the runtime sets it
# when it loads, as a forked child replaces it, and as other Ractors read it.
class ProcessTest < Minitest::Test
  include RuntimeProcess

  parallelize_me!

  # Reads the active red rabbit's ID in the main Ractor and in another one.
  READ = <<~RUBY
    p [PokaYokeMutation::Active.id, Ractor.new { PokaYokeMutation::Active.id }.value]
  RUBY

  # Makes a hit in another Ractor, and prints what the recorder holds once it
  # has drained.
  LOADED_HIT = <<~RUBY
    require "pym/project_process/runtime"
    module PokaYokeMutation
      p Ractor.new { PokaYokeMutation::Active.hit(7) }.value
      ProjectProcess::Runtime::RECORDER.drain
      p ProjectProcess::Runtime::RECORDER.static.to_a
    end
  RUBY
  private_constant(:LOADED_HIT, :READ)

  def errors_loading_under(version)
    program = "Object.send(:remove_const, :RUBY_VERSION)\nRUBY_VERSION = #{version.inspect}\n" \
      "require 'pym/project_process/runtime'"
    run_program(program, {}, all: true).last
  end

  # The orchestrator tells the user about an unsupported Ruby, once for the
  # verification, so a process that runs the poka-yokes leaves its standard
  # error to them.
  def test_loading_the_runtime_writes_nothing_to_standard_error_on_any_ruby
    assert_equal([[], []], %w[3.3.9 4.0.0].map { |version| errors_loading_under(version) })
  end

  def test_an_id_in_the_environment_is_active_from_the_start
    output, = run_program("require 'pym/project_process/runtime'\n#{READ}", { PYM_ACTIVE_RED_RABBIT: "7" })

    assert_equal("[7, 7]\n", output)
  end

  def test_with_no_id_in_the_environment_no_red_rabbit_is_active
    output, = run_program("require 'pym/project_process/runtime'\n#{READ}")

    assert_equal("[nil, nil]\n", output)
  end

  def test_the_holder_is_shareable
    output, = run_program("require 'pym/project_process/runtime'\np Ractor.shareable?(PokaYokeMutation::Active)")

    assert_equal("true\n", output)
  end

  def test_a_red_rabbit_test_records_no_hit
    program = "require 'pym/project_process/runtime'\np PokaYokeMutation::Active.hit(7)\n" \
      "module PokaYokeMutation; p ProjectProcess::Runtime::RECORDER.static; end"

    assert_equal("nil\n#{Set.new.inspect}\n", run_program(program, { PYM_ACTIVE_RED_RABBIT: "7" }).first)
  end

  def test_with_no_red_rabbit_active_a_hit_is_recorded
    program = "require 'pym/project_process/runtime'\np PokaYokeMutation::Active.hit(7, 8)\n" \
      "module PokaYokeMutation; p ProjectProcess::Runtime::RECORDER.static; end"

    assert_equal("nil\n#{Set[7, 8].inspect}\n", run_program(program).first)
  end

  # A process that records hits starts a collector at its first Ractor.new,
  # so a hit from another Ractor reaches the recorder when it drains.
  def test_a_hit_in_another_ractor_while_the_runtime_loads_reaches_the_recorder
    assert_equal("nil\n[7]\n", run_program(LOADED_HIT).first)
  end

  # The collector starts at the project's first Ractor.new, so a project that
  # makes none runs with no Ractor of the runtime's and no line about one.
  def test_a_project_that_makes_no_ractor_gets_none
    assert_equal(["1\n", []], run_program("require 'pym/project_process/runtime'\np Ractor.count", {}, all: true))
  end

  # A red rabbit test records no hit, so it has no collector to start.
  def test_the_prepend_on_ractor_is_installed_only_where_a_collector_can_start
    program = "require 'pym/project_process/runtime'\n" \
      "module PokaYokeMutation; p Ractor.singleton_class.include?(ProjectProcess::Runtime::FirstRactor); end"
    outputs = [{}, { PYM_ACTIVE_RED_RABBIT: "7" }].map { |environment| run_program(program, environment).first }

    assert_equal(%W[true\n false\n], outputs)
  end

  def test_a_hit_in_another_ractor_in_a_red_rabbit_test_records_nothing
    program = "require 'pym/project_process/runtime'\np Ractor.new { PokaYokeMutation::Active.hit(7) }.value"

    assert_equal("nil\n", run_program(program, { PYM_ACTIVE_RED_RABBIT: "7" }).first)
  end

  def test_a_red_rabbit_test_records_no_load
    program = <<~RUBY
      require "pym/project_process/runtime"
      module PokaYokeMutation
        ProjectProcess::Runtime::RECORDER.poka_yoke_started(:first)
        p PokaYokeMutation::Active.load_began("/app/lib/invoice.rb")
        p ProjectProcess::Runtime::RECORDER.loaded.to_a
      end
    RUBY

    assert_equal("nil\n[]\n", run_program(program, { PYM_ACTIVE_RED_RABBIT: "7" }).first)
  end

  def test_code_compiled_before_the_replacement_reads_the_new_holder_in_every_ractor
    program = <<~RUBY
      require "pym/project_process/runtime"
      def active = ::PokaYokeMutation::Active.id
      before = active
      module PokaYokeMutation; ProjectProcess::Runtime.activate_red_rabbit(9); end
      p [before, active, Ractor.new { ::PokaYokeMutation::Active.id }.value]
    RUBY

    assert_equal(["[nil, 9, 9]\n", []], run_program(program))
  end
end
