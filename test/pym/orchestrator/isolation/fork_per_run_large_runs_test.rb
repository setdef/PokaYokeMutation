# frozen_string_literal: true

require_relative("../../../fixtures/pym_paths")
require_relative("../../../support/child_processes")
require_relative("../../../support/locked_gems")
require_relative("../../../support/testing")
require "fileutils"
require "json"
require "pym/orchestrator/test_runner_advice"
require "pym/shared_kernel/verification/red_rabbit_test"
require "rbconfig"
require "tmpdir"

module PokaYokeMutation
  # Whether the adapter that forks lands runs whose lines overfill both pipes
  # between the orchestrator and the parent that forks. Each run lists
  # 200 tests whose names are 237 characters long, so its line to the parent
  # is larger than a pipe holds, and its child writes two lines for each test,
  # which the parent relays. What fills the pipes is bytes, and what costs
  # time is tests: each test that a child runs costs the processes about a
  # millisecond of CPU, so long names fill the pipes with few tests. A real
  # orchestrator, in a process of its own so that the test can end it if it
  # hangs, runs them four at a time in a real parent that loads the isolation
  # contract's sample project with those 200 tests. Whether the parent fills
  # its results' pipe before the orchestrator has written a run depends on how
  # fast each side goes, so the test gives 16 runs, enough that an orchestrator
  # that waits to write each run always hangs. Where the system has no fork, a
  # scripted parent answers each run with the same lines, which fill the pipes
  # the same way.
  class ForkPerRunLargeRunsTest < Minitest::Test
    include ChildProcesses

    parallelize_me!

    SCRIPT = <<~RUBY
      require "json"
      require "pym/orchestrator/configure/config"
      require "pym/orchestrator/isolation/fork_per_run"
      require "pym/orchestrator/test_runner_advice"
      require "pym/shared_kernel/verification/red_rabbit_test"
      module PokaYokeMutation

        cache, root, runs_file, scripted, forks = ARGV
        require scripted
        runs = JSON.parse(File.read(runs_file)).map { |run| SharedKernel::Verification::RedRabbitTest.from_h(run) }
        launch = ScriptedParent.for_system(cache, root, forks: forks == "true", serves: true)
        adapter = Orchestrator::Isolation::ForkPerRun.new(cache, root, launch, advice: Orchestrator::TestRunnerAdvice)
        begin
          adapter.start(Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", concurrency: 4))
          statuses = []
          adapter.run_all(runs) { |result| statuses << result.status }
          $stdout.puts(JSON.generate(statuses))
        ensure
          adapter.stop
        end
      end
    RUBY
    # Far more than the runs take, which is about a second with the sample
    # project's load, and far less than the test's bound.
    RUN_SECONDS = 30
    SampleProject = Testing::IsolationContract::SampleProject
    SCRIPTED = File.expand_path("../../../fixtures/scripted_parent/scripted_parent.rb", __dir__)
    PROGRAM = [*PymPaths::LEAN_RUBY, "-e", SCRIPT].freeze
    private_constant(:SCRIPT, :RUN_SECONDS, :SampleProject, :SCRIPTED, :PROGRAM)

    def test_runs_whose_lines_overfill_both_pipes_all_land
      # The orchestrator's temporary folders go in one of the test's, which
      # the test deletes even when it has to kill the orchestrator.
      folder = Dir.mktmpdir("pym-large-runs-")

      SampleProject.open(static: false) { |sample| assert_all_land(sample, folder) }
    ensure
      FileUtils.remove_entry(folder, true) if folder
    end

    private def assert_all_land(sample, folder)
      names = poka_yoke_names
      write_tests(sample, names)
      reader, pid = orchestrate(sample, folder, runs_for(names))

      assert(ended_within?(pid, RUN_SECONDS), "The orchestrator still ran after #{RUN_SECONDS} seconds.")
      assert_equal(["FalselyAccepted"] * 16, JSON.parse(reader.read))
    ensure
      reader&.close
      # The orchestrator's end closes the pipe whose end ends the parent.
      kill_and_reap(pid) if pid
    end

    private def poka_yoke_names
      Array.new(200) { |number| format("test_number_%<number>04d_%<text>s", number:, text: "long_" * 44) }
    end

    private def write_tests(sample, names)
      methods = names.map { |name| "  def #{name} = pass\n" }
      source = %(require "test_helper"\nclass ManyTest < Minitest::Test\n#{methods.join}end\n)
      File.write(File.join(sample.root, "test", "many_test.rb"), source)
    end

    private def runs_for(names)
      ids = names.map { |name| "ManyTest##{name}" }
      (1..16).map do |id|
        SharedKernel::Verification::RedRabbitTest.new(
          red_rabbit: SampleProject.red_rabbit(id),
          static: false,
          poka_yoke_ids: ids,
          controls: ids,
          timeout_ms: 30_000
        )
      end
    end

    # Process.spawn takes only string keys, which RuboCop's Style/StringHashKeys
    # forbids in a literal.
    private def orchestrate(sample, folder, runs)
      runs_file = File.join(folder, "runs.json")
      File.write(runs_file, JSON.generate(runs.map(&:as_json)))
      reader, writer = IO.pipe
      environment = LockedGems.environment.merge({ TMPDIR: folder }.transform_keys(&:to_s))
      command = [*PROGRAM, sample.cache, sample.root, runs_file, SCRIPTED, Process.respond_to?(:fork).to_s]
      pid = Process.spawn(environment, *command, out: writer)
      writer.close
      [reader, pid]
    end
  end
end
