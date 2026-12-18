# frozen_string_literal: true

require_relative("../../support/project_side_stand_ins")
require "pym/project_process/fresh"
require "pym/project_process/runtime/active_red_rabbit"
require "pym/project_process/runtime/recording"
require "tmpdir"

module PokaYokeMutation
  # What a fresh process does with the test in its file, with stand-ins for
  # what would end the process or load the project, so it runs in this process
  # on every system: a red rabbit test, and the green rabbit test.
  class ProjectProcessFreshTest < Minitest::Test
    GreenRabbitTest = SharedKernel::Protocol::RunMessages::GreenRabbitTest
    UnsupportedError = SharedKernel::Generic::UnsupportedError
    private_constant(:GreenRabbitTest, :UnsupportedError)

    parallelize_me!

    include IsolationStandIns
    include ProjectSideStandIns

    Outcome = Data.define(:calls, :code, :lines, :open_handles)
    private_constant(:Outcome)

    def fresh(run, holder, runner, sent = "\n")
      Dir.mktmpdir do |folder|
        paths = %w[run results].map { |name| File.join(folder, name) }
        File.binwrite(paths.first, run.to_json)
        finisher = Finisher.new
        called(runner, paths, sent, [finisher, holder])
        Outcome.new(runner.calls, finisher.code, *written(paths.last))
      end
    end

    def called(runner, paths, sent, ending)
      input = sending(sent)
      start = ProjectProcess::FreshStart.new(
        ProjectProcess::NewGroups.new(SharedKernel::Generic::Processes::RecordedGroups.new(nil)), input
      )
      works = ProjectProcess::FreshWorks.new(runner:)
      ProjectProcess::Fresh.new(works, *paths, start).call(*ending, GreenRabbitTestPokaYokes)
    ensure
      input&.close
    end

    def sending(sent)
      reader, writer = IO.pipe
      writer.write(sent)
      writer.close
      reader
    end

    def written(path)
      handles = ObjectSpace.each_object(File).count { |file| !file.closed? && file.path == path }
      [File.read(path).lines.map { |line| JSON.parse(line) }, handles]
    end

    def active(id)
      ProjectProcess::Runtime::ActiveRedRabbit.new(id:)
    end

    def kinds(outcome)
      outcome.lines.map { |line| line.keys.first }
    end

    def static_run(id)
      fresh(sample_run(5, static: true), active(id), Runner.new("failed"))
    end

    def green_rabbit_test(holder)
      fresh(GreenRabbitTest.within(5), holder, Runner.new("passed", %w[A#test_a B#test_b]))
    end

    def test_a_static_run_loads_the_poka_yokes_runs_its_run_and_writes_each_poka_yoke
      outcome = static_run(5)

      assert_equal([[:load_poka_yokes], [:run, ["SampleTest#test_value"], true]], outcome.calls)
      assert_equal([0, %w[started finished ended]], [outcome.code, kinds(outcome)])
    end

    def test_a_process_whose_input_ends_before_it_may_start_runs_no_poka_yoke
      outcome = fresh(sample_run(5, static: true), active(5), Runner.new("failed"), "")

      assert_equal([[], 1, ["error"]], [outcome.calls, outcome.code, kinds(outcome)])
    end

    def test_a_static_run_of_another_red_rabbit_than_the_active_one_runs_no_poka_yoke
      outcome = static_run(6)

      assert_equal([[], 1], [outcome.calls, outcome.code])
      assert_includes(outcome.lines.last["error"], "red rabbit 6 active")
    end

    def test_a_run_that_returns_leaves_no_open_handle_on_its_results_file
      assert_equal(0, static_run(5).open_handles)
    end

    def test_the_green_rabbit_test_loads_the_poka_yokes_runs_each_once_and_writes_what_it_found
      outcome = green_rabbit_test(ProjectProcess::Runtime::Recording.new(collector: nil))

      assert_equal([[:load_poka_yokes], [:run, %w[A#test_a B#test_b], true]], outcome.calls)
      assert_equal([0, %w[started finished started finished result ended]], [outcome.code, kinds(outcome)])
      assert_equal(%w[A#test_a B#test_b], outcome.lines.dig(4, "result", "buckets").keys)
    end

    def test_poka_yokes_that_raise_while_they_load_are_marked_as_failing_to_load
      runner = Runner.new("passed", NameError.new("uninitialized constant Shop"))
      outcome = fresh(GreenRabbitTest.within(5), ProjectProcess::Runtime::Recording.new(collector: nil), runner)

      assert_equal([1, %w[load_error error]], [outcome.code, kinds(outcome)])
      assert_equal("NameError: uninitialized constant Shop", outcome.lines.first["load_error"])
    end

    def test_poka_yokes_that_cant_run_here_are_marked_as_unsupported_and_not_as_failing_to_load
      runner = Runner.new("passed", UnsupportedError.new("The test class ShopTest can't run here."))
      outcome = fresh(GreenRabbitTest.within(5), ProjectProcess::Runtime::Recording.new(collector: nil), runner)

      assert_equal([1, %w[unsupported error]], [outcome.code, kinds(outcome)])
      assert_equal("The test class ShopTest can't run here.", outcome.lines.first["unsupported"])
    end

    def test_the_green_rabbit_test_with_a_red_rabbit_active_runs_no_poka_yoke
      outcome = green_rabbit_test(active(4))

      assert_equal([[], 1], [outcome.calls, outcome.code])
      assert_includes(
        outcome.lines.last["error"],
        "The process has red rabbit 4 active, from PYM_ACTIVE_RED_RABBIT, and what pym gave it to run, " \
          '{"green_rabbit_test":true}, needs no red rabbit active.'
      )
    end
  end
end
