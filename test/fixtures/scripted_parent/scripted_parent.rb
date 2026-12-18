# frozen_string_literal: true

require_relative("../../fixtures/pym_paths")
# The isolation code that it drives is loaded by whoever uses it, after
# SimpleCov starts or in a process that measures nothing.
require "rbconfig"
require "tmpdir"

module PokaYokeMutation
  # A launch of the adapter that forks, for a system that has no fork, which
  # starts a process that speaks the parent's side of the protocol in place of
  # the parent that forks: it says it is ready, takes the lines of runs until
  # the adapter closes its end, and then ends. It starts the process in the
  # group that the system gives it, as the real launch does. With +server+, it
  # first starts a process that outlives it and writes that process's ID to
  # the file +server+, as a test helper that starts a server does. With
  # +ends+ set to :loading it ends before it says it is ready, and with :run it
  # ends when the first run arrives. With +serves+ set, it answers each run as
  # a parent whose child ran each of the run's tests and passed them all.
  class ::ScriptedParent
    SCRIPT = <<~RUBY.freeze
      module PokaYokeMutation
        $stdout.sync = true
        require "json"
        require "pym/shared_kernel/verification/poka_yoke"
        require "pym/shared_kernel/verification/poka_yoke_result"
        ends, server, serves = ARGV
        unless server.empty?
          sleeper = Process.spawn(*#{LeanRuby::COMMAND.inspect}, "-e", "sleep(60)", in: File::NULL, out: File::NULL, err: File::NULL)
          File.write(server, sleeper.to_s)
        end
        exit!(1) if ends == "loading"
        $stdout.puts('{"ready":true}')
        if ends == "run"
          $stdin.gets
          exit!(1)
        end
        while (line = $stdin.gets)
          next unless serves == "true"

          run = JSON.parse(line)
          next if run.key?("retire")

          key = { "red_rabbit" => run.fetch("red_rabbit").fetch("id") }
          run.fetch("poka_yoke_ids").each do |id|
            poka_yoke = SharedKernel::Verification::PokaYoke.new(id:, name: id.split("#").last, file: "test/sample_test.rb", location: nil)
            result = SharedKernel::Verification::PokaYokeResult.new(poka_yoke:, status: "passed", failure_message: nil, duration_ms: 0.5)
            $stdout.puts(JSON.generate(key.merge("message" => { "started" => poka_yoke.as_json })))
            $stdout.puts(JSON.generate(key.merge("message" => { "finished" => result.as_json })))
          end
          ending = { "exit_status" => 0, "signal" => nil, "timed_out" => false, "duration_ms" => 1, "errors" => "" }
          $stdout.puts(JSON.generate(key.merge("message" => { "ended" => true })))
          $stdout.puts(JSON.generate(key.merge("exited" => ending)))
        end
      end
    RUBY
    private_constant(:SCRIPT)

    # The launch of the parent that this system has: the real one where the
    # system has fork, with its cache in +cache+ and the project in +root+,
    # starting the parent through +process+, and a scripted one with the given
    # +behavior+ where it has none. +forks+ says which, as the system does by
    # default.
    def self.for_system(cache, root, process = Process, forks: Process.respond_to?(:fork), **behavior)
      if forks
        return Orchestrator::Isolation::ParentLaunch.new(
          cache,
          root,
          SharedKernel::Generic::Processes::Host.with(process)
        )
      end

      new(**behavior)
    end

    def initialize(grace: Orchestrator::Isolation::ParentProcess::GRACE_SECONDS, server: "", ends: nil, serves: false)
      @grace = grace
      @serves = serves
      @server = server
      @ends = ends.to_s
    end

    # The parent process that this launch started for +_recipe+. The script
    # ignores +_max_test_runner_reuse+, which the real launch gives its parent.
    def call(_recipe, _max_test_runner_reuse)
      reader, writer = IO.pipe
      results, output = IO.pipe
      child = SharedKernel::Generic::Processes::ChildProcess.started({}) { |group| spawn(reader, output, group) }
      [reader, output].each(&:close)
      pipes = Orchestrator::Isolation::ParentPipes.new(commands: writer, results:)
      Orchestrator::Isolation::ParentProcess.new(child, pipes, Dir.mktmpdir("pym-fork-"), @grace)
    end

    private def spawn(input, output, group)
      options = { in: input, out: output, err: File::NULL, **group.spawn_options }
      # Without the bundle's setup, which only slows the start of a process
      # that loads nothing of the project's.
      # Spawn takes only string keys, which RuboCop's Style/StringHashKeys
      # forbids in a literal.
      environment = { RUBYOPT: nil, BUNDLER_SETUP: nil, BUNDLE_GEMFILE: nil }.transform_keys(&:to_s)
      Process.spawn(environment, *PymPaths::LEAN_RUBY, "-e", SCRIPT, @ends, @server, @serves.to_s, options)
    end
  end
end
