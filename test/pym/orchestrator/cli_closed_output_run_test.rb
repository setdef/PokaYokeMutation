# frozen_string_literal: true

require_relative("../../support/pipeline_run")
require_relative("../../support/sample_values")
require_relative("../../test_helper")
require "pym/orchestrator/cli"

module PokaYokeMutation
  # Checks that a run whose standard output closes while it writes the report
  # stops its adapters and closes its isolations before the command ends, as for
  # any other end of a run.
  class CLIClosedOutputRunTest < Minitest::Test
    parallelize_me!

    include PipelineRun
    include SampleValues

    PASSED = "In the green rabbit test, 1 poka-yoke accepted your unchanged code in 0 seconds: 0 ms inside " \
      "the poka-yoke and 1 ms outside it, which pym adds to each red rabbit's time limit.\n"
    public_constant(:PASSED)

    # Stands in for standard output after its reader has gone.
    class Closed < StringIO
      def puts(*)
        raise(Errno::EPIPE)
      end
    end

    # Hands the pipeline the streams that the command gives it, and a reporter
    # that writes the end of the run to standard output.
    class Reporting
      def initialize(&verification)
        @verification = verification
      end

      def call(config, streams, _color)
        reporter = lambda do |event|
          streams.stdout.puts("report") if event.is_a?(Orchestrator::Events::RunCompleted)
        end
        @verification.call([reporter], Orchestrator::Log.new(streams.stderr)).call(config)
      end
    end

    def test_a_run_whose_report_cannot_be_written_stops_its_adapters_closes_its_isolations_and_ends_like_sigpipe
      isolations = Isolations.new(found:)
      FileUtils.mkdir_p(File.join(@root, "test"))
      err = StringIO.new
      pipeline = Reporting.new { |reporters, log| verification(isolations, reporters, log:) }
      cli = Orchestrator::CLI.new(stdout: Closed.new, stderr: err, env: {}, root: @root, pipeline:)
      status = cli.call(%w[verify --scope lib/**/*.rb])

      # Nothing is written about the closed output: standard error holds only the green rabbit test's line.
      assert_equal([141, PASSED, ["runtime stop", "static stop"]], [status, err.string, isolations.calls.last(2)])
      refute_predicate(isolations, :open?)
    end
  end
end
