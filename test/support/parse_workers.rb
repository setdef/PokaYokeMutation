# frozen_string_literal: true

require_relative("../fixtures/lean_ruby")
require_relative("../fixtures/pym_paths")
require_relative("../test_helper")
require_relative("child_processes")
require_relative("locked_gems")
require "pym/orchestrator/language_constructs/instrumenter"
require "rbconfig"
require "tmpdir"

module PokaYokeMutation
  module ::ParseWorkers
    include ChildProcesses

    # Each stand-in writes a file named for its process ID in the folder that
    # ARGV[0] names, and waits until ARGV[1] of them have, so that a test knows
    # every process that ever started.
    RECORD = <<~RUBY
      $stdout.sync = true
      File.write(File.join(ARGV[0], Process.pid.to_s), "")
      sleep(0.01) until Dir.children(ARGV[0]).size >= Integer(ARGV[1])
    RUBY
    TAKE = "$stdin.gets; $stdin.gets"
    BEHAVIORS = {
      real: 'require "pym/parse_worker"; ' \
        "module PokaYokeMutation; ParseWorker.serve(RUBY_VERSION); end",
      ends_at_once: "exit 3",
      dies_after_taking_the_job: "#{TAKE}; exit 2",
      never_answers: "#{TAKE}; sleep",
      dies_with_a_message: "#{TAKE}; warn('boom'); exit 2",
      answers_with_text: "#{TAKE}; puts('oops'); sleep",
      answers_with_json_that_is_no_verdict: "#{TAKE}; puts('{\"id\":999}'); sleep",
    }.freeze
    private_constant(:BEHAVIORS, :RECORD, :TAKE)

    # The real worker loads the library, and each stand-in loads nothing.
    def worker_command(behavior, folder, count)
      ruby = (behavior == :real) ? PymPaths::RUBY : LeanRuby::COMMAND
      [LockedGems.environment, *ruby, "-e", "#{RECORD}#{BEHAVIORS[behavior]}", folder, count.to_s]
    end

    def started(folder)
      Dir.children(folder).map { |name| Integer(name, 10) }
    end

    def plains(count)
      Array.new(count) do |index|
        replacement = index.odd? ? "y +" : "y"
        red_rabbit = SharedKernel::Verification::RedRabbit.new(
          id: index + 1, file: "lib/x.rb", construct_name: "Case", start_offset: 4, end_offset: 5, replacement:
        )
        node = Orchestrator::LanguageConstructs::Instrumenter::Span.new(start_offset: 4, end_offset: 5)
        Orchestrator::LanguageConstructs::Instrumenter::PlainRedRabbit.new(red_rabbit:, bodies: [], node:)
      end
    end

    def with_workers
      Dir.mktmpdir do |folder|
        yield(folder)
      ensure
        assert_none_running(started(folder))
      end
    end

    def assert_none_running(pids)
      assert_empty(pids.select { |pid| running?(pid) }, "Processes left running.")
    end
  end
end
