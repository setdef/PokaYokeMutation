# frozen_string_literal: true

require_relative("../../support/project_side_stand_ins")
require "pym/project_process/ahead"
require "tmpdir"

module PokaYokeMutation
  # What a process started ahead of its red rabbit test does, with stand-ins for
  # what would end the process, load the project, or make a red rabbit active,
  # so it runs in this process on every system: it loads the poka-yokes, waits
  # on its standard input until its red rabbit test is released, and only then
  # makes the red rabbit active and runs its controls.
  class ProjectProcessAheadTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns
    include ProjectSideStandIns

    Outcome = Data.define(:calls, :active, :code, :lines, :seen_while_loading, :unread)
    private_constant(:Outcome)

    def ahead(runner, sent)
      input, unread = sending(sent)
      seen = peeking(runner, input)
      runtime = ProjectSideStandIns::Runtime.new
      finisher = Finisher.new
      lines = in_folder { |paths| ProjectProcess::Ahead.build(runner, paths).call(input, finisher, runtime) }
      Outcome.new(runner.calls, runtime.active, finisher.code, lines, seen.first, unread.read)
    ensure
      [input, unread].compact.each(&:close)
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

    def in_folder
      Dir.mktmpdir do |folder|
        run, results = %w[run results].map { |name| File.join(folder, name) }
        File.binwrite(run, sample_run(9).to_json)
        yield([run, results])
        File.read(results).lines.map { |line| JSON.parse(line).keys.first }
      end
    end

    def test_a_released_process_makes_its_runs_red_rabbit_active_after_the_poka_yokes_loaded_and_runs_its_poka_yokes
      outcome = ahead(Runner.new("failed"), "\n")

      assert_equal([[:load_poka_yokes], [:run, ["SampleTest#test_value"], true]], outcome.calls)
      assert_equal([9, 0, %w[started finished ended]], [outcome.active, outcome.code, outcome.lines])
    end

    def test_the_poka_yokes_find_nothing_on_standard_input_while_they_load
      assert_equal(["", ""], ahead(Runner.new, "\n").then { |outcome| [outcome.seen_while_loading, outcome.unread] })
    end

    def test_a_process_whose_input_ends_before_its_run_is_released_runs_no_poka_yoke
      outcome = ahead(Runner.new, "")

      expected = [[[:load_poka_yokes]], nil, 1, ["error"]]

      assert_equal(expected, [outcome.calls, outcome.active, outcome.code, outcome.lines])
    end

    def test_a_process_whose_poka_yokes_fail_to_load_never_waits_for_its_run
      outcome = ahead(Runner.new("passed", NameError.new("uninitialized constant Shop")), "\n")

      assert_equal([nil, 1, %w[load_error error], "\n"], [outcome.active, outcome.code, outcome.lines, outcome.unread])
    end
  end
end
