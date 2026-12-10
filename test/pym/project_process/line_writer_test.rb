# frozen_string_literal: true

require_relative("../../support/isolation_stand_ins")
require "pym/project_process/bundle_setup_error"
require "pym/project_process/relay"
require "pym/project_process/run_report"
require "pym/shared_kernel/generic/processes/ending"
require "stringio"

module PokaYokeMutation
  # What the writers of lines write: a run's report in its own process, and the
  # fork parent's relay to the orchestrator.
  class LineWriterTest < Minitest::Test
    Ending = SharedKernel::Generic::Processes::Ending
    private_constant(:Ending)

    parallelize_me!

    include IsolationStandIns

    def written(writer_class)
      io = StringIO.new
      yield(writer_class.new(io))
      io.string.lines.map { |line| JSON.parse(line, symbolize_names: true) }
    end

    def concluded(&)
      code = nil
      lines = written(ProjectProcess::RunReport) { |report| code = report.conclude(&) }
      [lines, code]
    end

    def test_the_report_writes_each_start_and_result_on_a_line_of_its_own
      lines = written(ProjectProcess::RunReport) do |report|
        report.poka_yoke_started(sample_poka_yoke)
        report.poka_yoke_finished(sample_result("failed", failure_message: "Expected 90"))
      end

      assert_equal(%i[started finished], lines.map { |line| line.keys.first })
      assert_equal("Expected 90", lines.last.dig(:finished, :failure_message))
    end

    def test_the_writer_turns_on_sync_so_a_write_survives_exit_bang
      io = StringIO.new
      io.sync = false
      ProjectProcess::RunReport.new(io)

      assert_predicate(io, :sync)
    end

    def test_a_block_that_finishes_ends_with_ended_and_status_zero
      assert_equal([[{ ended: true }], 0], concluded { nil })
    end

    def test_a_block_that_raises_ends_with_its_error_and_status_one
      [RuntimeError.new("broken"), SystemExit.new(2, "exit"), LoadError.new("no such file")].each do |error|
        assert_equal([[{ error: "#{error.class}: #{error.message}" }], 1], concluded { raise(error) })
      end
    end

    def test_a_relay_whose_block_raises_gives_the_backtrace_of_the_error_with_it
      raised = RuntimeError.new("broken")
      lines = written(ProjectProcess::Relay) do |relay|
        assert_equal(1, relay.conclude { raise(raised) })
      end

      assert_equal([{ error: "RuntimeError: broken", backtrace: raised.backtrace }], lines)
      assert_kind_of(Array, raised.backtrace)
    end

    def test_a_run_report_whose_block_raises_writes_the_error_alone_because_a_message_of_a_run_has_one_key
      lines, = concluded { raise(ArgumentError, "broken") }

      assert_equal([:error], lines.flat_map(&:keys))
    end

    def test_an_interrupt_goes_through_with_nothing_written
      lines = written(ProjectProcess::RunReport) do |report|
        assert_raises(Interrupt) { report.conclude { raise(Interrupt) } }
      end

      assert_empty(lines)
    end

    def test_a_write_to_a_pipe_whose_reader_has_gone_does_nothing
      reader, writer = IO.pipe
      reader.close

      assert_nil(ProjectProcess::RunReport.new(writer).poka_yoke_started(sample_poka_yoke))
    ensure
      writer&.close
    end

    def test_a_bundle_that_cant_be_set_up_is_one_line_with_what_the_setup_raised
      raised = ProjectProcess::BundleSetupError.new("Bundler::GemNotFound: Could not find gem 'shop'")
      lines = written(ProjectProcess::RunReport) { |report| report.unbundled(raised) }

      assert_equal([{ bundle_error: "Bundler::GemNotFound: Could not find gem 'shop'" }], lines)
    end

    def test_the_relay_writes_each_line_with_the_red_rabbit_of_its_run
      ending = Ending.new(exit_status: 0, signal: nil, timed_out: false, duration_ms: 2.5, errors: "")
      lines = written(ProjectProcess::Relay) do |relay|
        relay.ready
        relay.exited(sample_run(7), ending)
      end
      exited = { exit_status: 0, signal: nil, timed_out: false, duration_ms: 2.5, errors: "" }

      assert_equal([{ ready: true }, { red_rabbit: 7, exited: }], lines)
    end

    def test_the_relay_passes_each_child_line_on_as_json_or_as_null
      lines = written(ProjectProcess::Relay) do |relay|
        relay.message(sample_run(7), "{\"ended\":true}\n")
        relay.message(sample_run(7), "Run options: --seed 1\n")
      end

      assert_equal([{ red_rabbit: 7, message: { ended: true } }, { red_rabbit: 7, message: nil }], lines)
    end
  end
end
