# frozen_string_literal: true

require_relative("../fixtures/lean_ruby")
require_relative("parse_workers")
require "open3"

module PokaYokeMutation
  module ::ParseWorkerProcesses
    include ParseWorkers

    SERVE = 'require "pym/parse_worker"; module PokaYokeMutation; ParseWorker.serve(RUBY_VERSION); end'
    private_constant(:SERVE)

    def teardown
      @workers&.each(&:stop)
      @programs&.each { |pid| kill_and_reap(pid) }
    end

    def start(program = SERVE)
      ruby = (program == SERVE) ? PymPaths::RUBY : LeanRuby::COMMAND
      command = [LockedGems.environment, *ruby, "-e", "$stdout.sync = true; #{program}"]
      worker = Orchestrator::LanguageConstructs::Instrumenter::Parsing::WorkerProcess.start(command)
      (@workers ||= []) << worker
      worker
    end

    def popen_program(program)
      popen = Open3.popen2(LockedGems.environment, *LeanRuby::COMMAND, "-e", program)
      (@programs ||= []) << popen.last.pid
      popen
    end

    def plain
      plains(1).first
    end

    def wait_for_end(worker)
      sleep(0.01) while worker.running?
    end

    def asked(worker, plain, seconds = 20.0)
      worker.give("x = 1\n", seconds)
      worker.ask([plain])
      worker
    end

    def failure(worker)
      assert_raises(Orchestrator::LanguageConstructs::Instrumenter::Error) { yield(worker) }
    end
  end
end
