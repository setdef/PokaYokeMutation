# frozen_string_literal: true

require_relative("../../../fixtures/pym_paths")
require_relative("../../../support/child_processes")
require_relative("../../../support/locked_gems")
require_relative("../../../support/testing")
require "rbconfig"

module PokaYokeMutation
  # Whether the orchestrator can end while the parent that forks still runs, as
  # it does when a second signal stops its cleanup. Ruby waits for every
  # thread as it exits, so a thread that waits for the parent would keep the
  # orchestrator running until the parent ended, and the parent ends only once
  # the orchestrator's end closes the pipe of its runs. A real orchestrator, in
  # a process of its own, starts the parent of the isolation contract's sample
  # project, which the test writes for it, and then ends without stopping it.
  # Where the system has no fork, the parent is a scripted one.
  class ForkPerRunExitTest < Minitest::Test
    include ChildProcesses

    parallelize_me!

    SCRIPT = <<~RUBY
      require "pym/orchestrator/configure/config"
      require "pym/orchestrator/isolation/fork_per_run"
      require "pym/orchestrator/test_runner_advice"
      module PokaYokeMutation
        cache, root, scripted, forks = ARGV
        require scripted
        launch = ScriptedParent.for_system(cache, root, forks: forks == "true")
        adapter = Orchestrator::Isolation::ForkPerRun.new(cache, root, launch, advice: Orchestrator::TestRunnerAdvice)
        adapter.start(Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest"))
        $stdout.puts("started")
        $stdout.flush
      end
    RUBY
    # How long the orchestrator has to end once it has started the parent: far
    # more than a Ruby process takes to end, and far less than the wait that
    # never ends.
    ENDING_SECONDS = 10
    SCRIPTED = File.expand_path("../../../fixtures/scripted_parent/scripted_parent.rb", __dir__)
    PROGRAM = [*PymPaths::LEAN_RUBY, "-e", SCRIPT].freeze
    private_constant(:SCRIPT, :ENDING_SECONDS, :SCRIPTED, :PROGRAM)

    def test_the_orchestrator_ends_while_the_parent_it_started_still_runs
      Testing::IsolationContract::SampleProject.open(static: false) do |sample|
        reader, pid = orchestrate(sample)
        # The sample project loads in a second or two.
        started = reader.gets if reader.wait_readable(60)

        assert_equal(["started\n", true], [started, ended_within?(pid, ENDING_SECONDS)])
      ensure
        reader&.close
        # The orchestrator's end closes the pipe whose end ends the parent.
        kill_and_reap(pid) if pid
      end
    end

    private def orchestrate(sample)
      reader, writer = IO.pipe
      command = [*PROGRAM, sample.cache, sample.root, SCRIPTED, Process.respond_to?(:fork).to_s]
      pid = Process.spawn(LockedGems.environment, *command, out: writer)
      writer.close
      [reader, pid]
    end
  end
end
