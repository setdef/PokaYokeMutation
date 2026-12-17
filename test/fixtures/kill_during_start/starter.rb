# frozen_string_literal: true

# The program that `KillDuringStartTest` runs, with the marker's path and the
# mode ("forked" or "fresh") as its arguments. It starts a run's process as
# `pym` does, with a stand-in for Process that sends KILL to this program
# once the run's process has started a child of its own.
require_relative("../lean_ruby")
require "pym/orchestrator/isolation"
require "pym/orchestrator/isolation/fresh_folder"
require "pym/project_process/children"
require "pym/project_process/forking"
require "pym/project_process/workers"
require "pym/shared_kernel/generic/processes/job/system"
require "pym/shared_kernel/protocol/test_runner_recipe"
require "pym/shared_kernel/verification/red_rabbit_test"

module PokaYokeMutation
  RedRabbitTest = SharedKernel::Verification::RedRabbitTest
  private_constant(:RedRabbitTest)

  MARKER, MODE = ARGV

  # Writes the IDs of the run's process and its child, once both run, and runs
  # on.
  RUN = format(<<~'RUBY', lean: LeanRuby::COMMAND.inspect)
    child = Process.spawn(*%<lean>s, "-e", "sleep(60)", in: File::NULL)
    File.write("#{ARGV[0]}.tmp", "#{Process.pid} #{child}")
    File.rename("#{ARGV[0]}.tmp", ARGV[0])
    sleep(60)
  RUBY

  # Process, except that it sends KILL to this process once the run's
  # process has started and has started its child.
  module ::KilledOnStart
    def self.spawn(*arguments)
      return Process.spawn(*arguments) if arguments[1] == "/bin/sh"

      Process.spawn(*LeanRuby::COMMAND, "-e", RUN, MARKER, arguments.last.merge(out: $stdout)).tap { killed }
    end

    def self.fork(&)
      Process.fork(&).tap { killed }
    end

    def self.killed
      sleep(0.01) until File.exist?(MARKER)
      Process.kill(:KILL, Process.pid)
    end

    def self.method_missing(name, ...)
      Process.public_send(name, ...)
    end

    def self.respond_to_missing?(name, include_private = false)
      Process.respond_to?(name, include_private)
    end
  end

  # The run's work in a forked child: RUN, in the child's process, which
  # keeps its ID and its group.
  module ::Work
    def self.call(_report)
      exec(*LeanRuby::COMMAND, "-e", RUN, MARKER)
    end
  end

  module ::Streams
    def self.call(_errors)
      nil
    end
  end

  SharedKernel::Generic::Processes::Job::SYSTEM.join
  red_rabbit = SharedKernel::Verification::RedRabbit.new(
    id: 7, file: "lib/sample.rb", construct_name: "BooleanLiteral", start_offset: 0, end_offset: 4, replacement: "false"
  )
  run = RedRabbitTest.new(red_rabbit:, static: true, poka_yoke_ids: [], controls: [], timeout_ms: 60_000)
  if MODE == "forked"
    forking = ProjectProcess::Forking.new(Streams, SharedKernel::Generic::Processes::Host.with(KilledOnStart))
    ProjectProcess::Children.new(ProjectProcess::Workers.new(forking, 1) { Work }, nil).start(run, Work)
  else
    folder = Orchestrator::Isolation::FreshFolder.new(Dir.mktmpdir("run-", Dir.pwd))
    launch = Orchestrator::Isolation::FreshLaunch.new(Dir.pwd, Dir.pwd, SharedKernel::Generic::Processes::Host.with(KilledOnStart))
    launch.call(folder, Orchestrator::Isolation::SlottedRun.new(run:, slot: 0), SharedKernel::Protocol::TestRunnerRecipe.new("minitest"))
  end
  sleep(60)

  private_constant(:RUN)
end
