# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/configure/config"
require "pym/orchestrator/isolation"
require "pym/orchestrator/test_runner_advice"
require "tmpdir"

module PokaYokeMutation
  # What the fork adapter does with the green rabbit test in the orchestrator,
  # against a stand-in parent: a Ruby process, on every system, that answers the
  # green rabbit test with scripted lines.
  class ForkPerRunGreenRabbitTestTest < Minitest::Test
    Configure = Orchestrator::Configure
    Isolation = Orchestrator::Isolation
    TestRunnerAdvice = Orchestrator::TestRunnerAdvice
    private_constant(:Configure, :Isolation, :TestRunnerAdvice)

    include IsolationStandIns

    parallelize_me!

    # Says it is ready, and then answers a green rabbit test with a limit of one
    # minute with a poka-yoke that passed, one with a limit of half a minute with
    # a poka-yoke that passed and a process that Ruby lost the status of, and any
    # other with a poka-yoke that failed.
    PARENT = <<~RUBY
      require "json"
      $stdout.sync = true
      say = ->(object) { puts(JSON.generate({ green_rabbit_test: true, **object })) }
      puts(JSON.generate({ ready: true }))
      poka_yoke = { id: "SampleTest#test_value", name: "test_value", file: nil, location: nil }
      $stdin.each_line do |line|
        limit = JSON.parse(line).dig("green_rabbit_test", "timeout_ms")
        status = [60_000, 30_000].include?(limit) ? "passed" : "failed"
        result = { poka_yoke:, status:, failure_message: status == "failed" ? "Expected 90" : nil, duration_ms: 1.0 }
        found = { results: [result], buckets: {}, static_bucket: [1], files_loaded_in_poka_yokes: [], duration_ms: 1.0 }
        [{ started: poka_yoke }, { finished: result }, { result: found }, { ended: true }].each { |message| say.call({ message: }) }
        say.call({ exited: { exit_status: limit == 30_000 ? nil : 0, signal: nil, timed_out: false, duration_ms: 1.0, errors: "" } })
      end
    RUBY
    private_constant(:PARENT)

    # Starts the stand-in parent in place of the real one.
    class Launch
      def initialize(poka_yoke)
        @poka_yoke = poka_yoke
      end

      def call(_runner, _reuse)
        input, commands = IO.pipe
        results, output = IO.pipe
        child = SharedKernel::Generic::Processes::ChildProcess.started({}) do |group|
          @poka_yoke.start_process(*LeanRuby::COMMAND, "-e", PARENT, in: input, out: output, **group.spawn_options)
        end
        [input, output].each(&:close)
        pipes = Isolation::ParentPipes.new(commands:, results:)
        Isolation::ParentProcess.new(child, pipes, Dir.mktmpdir)
      end
    end
    private_constant(:Launch)

    def config(minutes)
      Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", green_rabbit_test_timeout_minutes: minutes)
    end

    def started
      Isolation::ForkPerRun.new("/cache", "/project", Launch.new(self), advice: TestRunnerAdvice).tap { |isolation| isolation.start(config(5)) }
    end

    def test_the_green_rabbit_test_gives_the_parent_its_limit_and_returns_what_it_found
      isolation = started
      found = isolation.green_rabbit_test(config(1))

      assert_equal([[1], ["passed"]], [found.static_bucket, found.results.map(&:status)])
    ensure
      isolation&.stop
    end

    def test_a_green_rabbit_test_that_failed_raises_and_stops_the_parent
      isolation = started
      error = assert_raises(Isolation::GreenRabbitTestError) { isolation.green_rabbit_test(config(2)) }

      assert_includes(error.message, "the poka-yoke SampleTest#test_value rejected your unchanged code")
      assert_raises(SharedKernel::Protocol::RunMessages::Error) { isolation.run_all([sample_run]) { nil } }
    end

    def test_a_green_rabbit_test_whose_status_the_parent_lost_stops_the_run_with_what_to_change_in_the_project
      isolation = started
      error = assert_raises(Isolation::GreenRabbitTestError) { isolation.green_rabbit_test(config(0.5)) }

      assert_includes(error.message, "Remove it from the code that the poka-yokes load")
    ensure
      isolation&.stop
    end

    def test_the_green_rabbit_test_needs_starting_first
      assert_raises(SharedKernel::Protocol::RunMessages::Error) { Isolation::ForkPerRun.new("/cache", advice: TestRunnerAdvice).green_rabbit_test(config(5)) }
    end
  end
end
