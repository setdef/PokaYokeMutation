# frozen_string_literal: true

# The program that `FreshLaunchCtrlCTest` runs, and `rake test` doesn't load.
# It stands in for a terminal and for the orchestrator. It starts a fresh
# run's process with the real `FreshLaunch`, and a bystander that shares its
# terminal as an ordinary child does, then sends Ctrl-C to its terminal. Once
# the Ctrl-C can reach neither of them any more, it writes a file named
# `settled` in the directory that is its first argument, and each of them
# that is still running ends. For each, it writes a file named `ended-` and
# the child's name, which holds how the child ended.
require_relative "../lean_ruby"
require_relative "../polling"
require_relative "terminal"
require "pym/orchestrator/isolation/fresh_folder"
require "pym/orchestrator/isolation/fresh_launch"
require "pym/orchestrator/isolation/slotted_run"
require "pym/shared_kernel/protocol/test_runner_recipe"
require "pym/shared_kernel/verification/red_rabbit"
require "pym/shared_kernel/verification/red_rabbit_test"

module PokaYokeMutation
  RedRabbitTest = SharedKernel::Verification::RedRabbitTest
  private_constant(:RedRabbitTest)

  DIRECTORY = ARGV.first
  SECONDS = 60

  # A Ruby program that notes its start and runs until the file named
  # `settled` is there. A Ctrl-C ends it with the system's default action, on
  # the thread that the system delivers the Ctrl-C on, so how it ended says
  # whether the Ctrl-C reached it, whenever that was.
  CHILD = <<~RUBY.freeze
    directory, name = ARGV
    trap("INT", "SYSTEM_DEFAULT")
    require #{File.expand_path('../polling', __dir__).dump}
    File.write(File.join(directory, "started-\#{name}"), "")
    Polling.within(#{SECONDS}, every: 0.01) { File.exist?(File.join(directory, "settled")) }
  RUBY

  # A stand-in for Process that starts the program above in the project
  # process's place, with the options that the launch gives it, and keeps how
  # each of its children ended, for whoever asks first and whoever asks after.
  class ::ChildLauncher
    attr_reader :run

    def initialize
      @statuses = {}
    end

    def spawn(_environment, *_command, options)
      @run = Process.spawn(*LeanRuby::COMMAND, "-e", CHILD, DIRECTORY, "run", **options)
    end

    def kill(*)
      Process.kill(*)
    end

    def wait2(pid, flags = 0)
      status = @statuses[pid] ||= Process.wait2(pid, flags)&.last
      status && [pid, status]
    end

    # How the child +pid+ ended, once it has, as a signal's name or an exit
    # status, or that it was still running when the time ran out.
    def ending(pid)
      Polling.within(SECONDS, every: 0.01) { wait2(pid, Process::WNOHANG) }
      status = @statuses[pid]
      return "running" unless status

      status.signaled? ? Signal.signame(status.termsig) : "exit #{status.exitstatus}"
    end
  end

  TERMINAL.open
  red_rabbit = SharedKernel::Verification::RedRabbit.new(
    id: 7, file: "lib/sample.rb", construct_name: "BooleanLiteral", start_offset: 0, end_offset: 4, replacement: "false"
  )
  run = RedRabbitTest.new(red_rabbit:, static: true, poka_yoke_ids: [], controls: [], timeout_ms: 60_000)
  launcher = ChildLauncher.new
  launch = Orchestrator::Isolation::FreshLaunch.new("/cache", Dir.pwd, SharedKernel::Generic::Processes::Host.with(launcher))
  slotted = Orchestrator::Isolation::SlottedRun.new(run:, slot: 0)
  running = launch.call(Orchestrator::Isolation::FreshFolder.made, slotted, SharedKernel::Protocol::TestRunnerRecipe.new("minitest"))
  children = { run: launcher.run, bystander: Process.spawn(*LeanRuby::COMMAND, "-e", CHILD, DIRECTORY, "bystander") }
  sleep(0.01) until children.each_key.all? { |name| File.exist?(File.join(DIRECTORY, "started-#{name}")) }
  TERMINAL.ctrl_c(children.values)
  File.write(File.join(DIRECTORY, "settled"), "")
  children.each { |name, pid| File.write(File.join(DIRECTORY, "ended-#{name}"), launcher.ending(pid)) }
  running.stop

  private_constant(:CHILD, :DIRECTORY, :SECONDS)
end
