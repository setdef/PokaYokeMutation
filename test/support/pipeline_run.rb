# frozen_string_literal: true

require_relative("../test_helper")
require "fileutils"
require "pym/orchestrator/cli/verify/preparing"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/log"
require "pym/orchestrator/red_rabbit_result"
require "pym/orchestrator/test_runner_advice"
require "pym/orchestrator/verification"
require "pym/shared_kernel/verification/project"
require "pym/shared_kernel/verification/project/ruby"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # What the tests of the pipeline share, so that they run on every system: two
  # stand-ins for the isolation adapters that record their calls, a reporter that
  # records its events, and a project with one source file. A test class that
  # includes it also includes SampleValues.
  module ::PipelineRun
    CLI = Orchestrator::CLI
    Configure = Orchestrator::Configure
    Log = Orchestrator::Log
    RedRabbitResult = Orchestrator::RedRabbitResult
    TestRunnerAdvice = Orchestrator::TestRunnerAdvice
    Verification = Orchestrator::Verification
    private_constant(:CLI, :Configure, :Log, :RedRabbitResult, :TestRunnerAdvice, :Verification)

    # Only ArithmeticOperator and BooleanLiteral have sites here: red rabbit 1
    # changes the first constant's value, red rabbit 2 the second's, and red
    # rabbit 3 the third's.
    SOURCE = "TOTAL = PRICE + FEE\nRATE = true\nOFF = false\n"
    TEST = "Shop::DiscountTest#test_rate"
    public_constant(:SOURCE, :TEST)

    def setup
      @root = Dir.mktmpdir("pym-pipeline-")
      FileUtils.mkdir_p(File.join(@root, "lib"))
      File.write(File.join(@root, "lib/cart.rb"), SOURCE)
      @reporters = [Reporter.new, Reporter.new]
    end

    # The project in the root, run with the Ruby that runs the suite.
    def project
      SharedKernel::Verification::Project.new(root: @root, ruby: SharedKernel::Verification::Project::Ruby.running)
    end

    def teardown
      FileUtils.remove_entry(@root)
    end

    def config(**)
      Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", concurrency: 1, **)
    end

    def found
      SharedKernel::Verification::GreenRabbitTestResult.new(
        results: [sample_result(status: "passed", failure_message: nil)],
        buckets: { TEST => [1] },
        static_bucket: [2],
        files_loaded_in_poka_yokes: [],
        duration_ms: 1.0
      )
    end

    def found_no_test
      SharedKernel::Verification::GreenRabbitTestResult.new(
        results: [],
        buckets: {},
        static_bucket: [],
        files_loaded_in_poka_yokes: [],
        duration_ms: 0.0
      )
    end

    # A verification of the project in the root, with the stages that the command gives it.
    def verification(isolations, reporters = @reporters, log: Log.new(StringIO.new), project: self.project, **)
      preparing = CLI::Verify::Preparing.new(project, log, advice: TestRunnerAdvice, parser: "Prism 2.1.0")
      Verification.new(isolations, reporters, preparing:, log:, **)
    end

    def run_pipeline(isolations, options: {}, warnings: StringIO.new, level: Log::DEFAULT)
      verification(isolations, log: Log.new(warnings, level)).call(config(**options))
    end

    # Stands in for an isolation adapter: records each call in `log`. Its green
    # rabbit test finds what `behavior[:found]` holds, or raises what
    # `behavior[:green_rabbit_test_raises]` holds, if anything, `run_all` raises what
    # `behavior[:raises]` holds, if anything, and it gives each red rabbit test the
    # status that `statuses` holds for its red rabbit.
    class Isolation
      def initialize(log, role, statuses, behavior = {})
        @log = log
        @role = role
        @statuses = statuses
        @behavior = behavior
      end

      def start(_config)
        record(:start)
      end

      def green_rabbit_test(_config)
        record(:green_rabbit_test)
        failure = @behavior[:green_rabbit_test_raises]
        raise(failure) if failure

        @behavior[:found]
      end

      def run_all(runs)
        record(:run_all, *runs.map { |run| run.red_rabbit.id })
        raises = @behavior[:raises]
        raise(raises) if raises

        runs.each { |run| yield(result(run)) }
      end

      def stop
        record(:stop)
      end

      private def record(*call)
        @log.record(@role, *call)
      end

      # A red rabbit test stops at the first poka-yoke that fails, so that
      # poka-yoke alone rejected the red rabbit.
      private def rejected_by(run)
        (@statuses[run.red_rabbit.id] == "Rejected") ? run.poka_yoke_ids.first(1) : []
      end

      private def result(run)
        RedRabbitResult.new(
          red_rabbit: run.red_rabbit,
          status: @statuses[run.red_rabbit.id],
          status_reason: nil,
          rejected_by: rejected_by(run),
          controls: run.controls,
          poka_yokes_completed: run.poka_yoke_ids.size,
          duration_ms: 1.0,
          static: run.static
        )
      end
    end

    # Stands in for the isolations: gives the two stand-ins for the
    # instrumented sources, keeps the sources, and records each stand-in's
    # calls, with whether the isolations were closed when the call came. Its
    # `open` beats the pulse it is given once when `behavior[:beats]` is true, as
    # an adapter does when a wait passes the time that the pulse is due, and
    # raises what `behavior[:open_raises]` holds, if anything, before it
    # gives the stand-ins. The runtime stand-in gives each red rabbit test the
    # status that `behavior[:runtime_statuses]` holds for its red rabbit.
    class Isolations
      attr_reader :calls, :sources

      def initialize(**behavior)
        @calls = []
        @behavior = behavior
        @open = false
      end

      def open(contents, pulse)
        @sources = contents.sources
        @open = true
        pulse.beat_if_due if @behavior[:beats]
        failure = @behavior[:open_raises]
        raise(failure) if failure

        yield(*adapters)
      ensure
        @open = false
      end

      def open?
        @open
      end

      # The two stand-ins, which record their calls here.
      def adapters
        [
          Isolation.new(self, :runtime, @behavior.fetch(:runtime_statuses, { 1 => "Rejected" }), @behavior),
          Isolation.new(self, :static, { 2 => "FalselyAccepted" }),
]
      end

      def record(*call)
        closed = " with the isolations closed" unless @open
        @calls << "#{call.join(' ')}#{closed}"
        nil
      end
    end

    # Records each event it receives.
    class Reporter
      attr_reader :events

      def initialize
        @events = []
      end

      def call(event)
        @events << event
      end
    end

    # A reporter that records each event as `Reporter` does, and then raises
    # `error` as it hears an event of the class `on`.
    class FailingReporter < Reporter
      def initialize(error, on: Object)
        super()
        @error = error
        @on = on
      end

      def call(event)
        super
        raise(@error) if event.is_a?(@on)
      end
    end
  end
end
