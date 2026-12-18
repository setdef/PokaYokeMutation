# frozen_string_literal: true

require_relative("../../support/project_side_stand_ins")
require "pym/project_process/ahead"
require "tmpdir"

module PokaYokeMutation
  # What a worker started ahead does, with stand-ins for what would end the
  # process, load the project, or make a red rabbit active, so it runs in this
  # process on every system: it waits on its standard input until it may start,
  # loads the poka-yokes, waits there until its red rabbit test is released,
  # and only then makes the red rabbit active and runs its controls, and then
  # does the same for each later red rabbit test that a line names, ringing
  # after each.
  class ProjectProcessAheadTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns
    include ProjectSideStandIns

    Outcome = Data.define(:calls, :active, :code, :lines, :seen_while_loading, :unread, :later_lines, :rings)
    private_constant(:Outcome)

    # Runs the block through the report, records the code that would end the
    # process, and stops the worker where it would end the process.
    class Finishing < ProjectSideStandIns::Finisher
      def process
        self
      end

      def exit!(code)
        @code = code
        throw(:exited)
      end
    end
    private_constant(:Finishing)

    # The stand-ins of one worker's run, and the pipe that it rings on.
    class Harness
      attr_reader :runtime

      def initialize
        @runtime = ProjectSideStandIns::Runtime.new
        @finisher = Finishing.new
        @rings, @bell = IO.pipe
      end

      def call(worker, input, run_path)
        tests = ProjectProcess::ReleasedTests.taken(input, @bell, run_path)
        catch(:exited) { worker.call(tests, @finisher, @runtime) }
      end

      def code
        @finisher.code
      end

      def rang
        @rings.read_nonblock(64, exception: false)
      end

      def close
        [@rings, @bell].each(&:close)
      end
    end
    private_constant(:Harness)

    def ahead(runner, sent = nil, &later)
      harness = Harness.new
      outcome = in_folder(later) { |paths, line| worked(harness, runner, paths, sent || line) }
      Outcome.new(runner.calls, harness.runtime.active, harness.code, *outcome, harness.rang)
    ensure
      harness&.close
    end

    def worked(harness, runner, paths, sent)
      input, unread = sending(sent)
      seen = peeking(runner, input)
      harness.call(ProjectProcess::Ahead.build(runner, paths), input, paths.first)
      [seen.first, unread.read]
    end

    def sending(sent)
      reader, writer = IO.pipe
      writer.write(sent)
      writer.close
      [reader, reader.dup]
    end

    def peeking(runner, input)
      seen = []
      runner.define_singleton_method(:load_poka_yokes) do
        seen << input.read
        super()
      end
      seen
    end

    def in_folder(later)
      Dir.mktmpdir do |folder|
        run, results, later_run, later_results = %w[run results later later_results].map do |name|
          File.join(folder, name)
        end
        File.binwrite(run, sample_run(9).to_json)
        File.binwrite(later_run, sample_run(11).to_json)
        seen = yield([run, results], later&.call(later_run, later_results))
        [kinds(results), *seen, kinds(later_results)]
      end
    end

    def kinds(results)
      File.exist?(results) ? File.read(results).lines.map { |line| JSON.parse(line).keys.first } : []
    end

    def test_a_released_process_makes_its_runs_red_rabbit_active_after_the_poka_yokes_loaded_and_runs_its_poka_yokes
      outcome = ahead(Runner.new("failed"), "\n\n")

      assert_equal([[:load_poka_yokes], [:run, ["SampleTest#test_value"], true]], outcome.calls)
      assert_equal([9, 0, %w[started finished ended]], [outcome.active, outcome.code, outcome.lines])
    end

    def test_a_worker_runs_each_later_red_rabbit_test_that_a_line_names_and_rings_after_each
      outcome = ahead(Runner.new) { |run, results| "\n\n#{JSON.generate([run, results])}\n" }
      done = %w[started finished ended]

      assert_equal([11, 0, done, done], [outcome.active, outcome.code, outcome.lines, outcome.later_lines])
      assert_equal("\n\n", outcome.rings)
    end

    def test_the_poka_yokes_find_nothing_on_standard_input_while_they_load
      assert_equal(["", ""], ahead(Runner.new, "\n\n").then { |outcome| [outcome.seen_while_loading, outcome.unread] })
    end

    def test_a_process_whose_input_ends_before_it_may_start_loads_nothing
      outcome = ahead(Runner.new, "")

      assert_equal([[], nil, 1, ["error"]], [outcome.calls, outcome.active, outcome.code, outcome.lines])
    end

    def test_a_process_whose_input_ends_before_its_run_is_released_runs_no_poka_yoke
      outcome = ahead(Runner.new, "\n")

      expected = [[[:load_poka_yokes]], nil, 1, ["error"]]

      assert_equal(expected, [outcome.calls, outcome.active, outcome.code, outcome.lines])
    end

    def test_a_process_whose_poka_yokes_fail_to_load_never_waits_for_its_run
      # Only the start: a process that waited for its run would find the pipe
      # ended, and say so in place of its poka-yokes' error.
      outcome = ahead(Runner.new("passed", NameError.new("uninitialized constant Shop")), "\n")

      assert_equal([nil, 1, %w[load_error error]], [outcome.active, outcome.code, outcome.lines])
    end
  end
end
