# frozen_string_literal: true

require_relative("isolation_stand_ins")
require_relative("project_side_stand_ins")
require_relative("scripted_children")
require "pym/project_process/fork_parent"
require "tmpdir"

module PokaYokeMutation
  # The loop of the parent that forks, in the test's process, with a stand-in
  # for the forking that starts a real Ruby process for each child or worker, so
  # the loop runs on every system. A test that includes it includes
  # IsolationStandIns too.
  module ::ForkParentServing
    # A test runner that loads no test, or raises when it loads.
    class Runner
      def initialize(error = nil, poka_yokes: [])
        @error = error
        @poka_yokes = poka_yokes
      end

      def load_poka_yokes
        raise(@error) if @error

        @poka_yokes
      end
    end

    # Serves +runs+, and then each of +stages+, a line count, the commands to
    # give once the results hold that many lines, and the seconds to wait
    # before them, if any, until the results hold +lines+.
    def served(runs, lines: 0, runner: ForkParentServing::Runner.new, limit: 1, stages: [])
      Dir.mktmpdir do |folder|
        path = File.join(folder, "results")
        File.write(path, "")
        input = feeder([[0, runs], *stages], path, lines)
        finisher = ProjectSideStandIns::Finisher.new
        File.open(path, "w") { |results| parent(runner, results, folder, limit).call(input, finisher) }
        input.close
        [File.foreach(path).map { |line| JSON.parse(line, symbolize_names: true) }, finisher.code]
      end
    end

    def feeder(stages, path, lines)
      count = "(File.exist?(#{path.inspect}) ? File.readlines(#{path.inspect}).size : Float::INFINITY)"
      given = stages.map do |(after, commands, pause)|
        text = commands.sum("") { |command| command.is_a?(String) ? command : "#{command.to_json}\n" }
        "sleep(0.01) until #{count} >= #{after}; sleep(#{pause || 0}); print(#{text.inspect})"
      end
      # Once the test has ended, the file is gone, and the feeder ends too.
      wait = "sleep(0.01) until #{count} >= #{lines}"
      pid, input = scripted("$stdout.sync = true; #{given.join('; ')}; #{wait}")
      Process.detach(pid)
      input
    end

    def parent(runner, results, folder, limit = 1)
      relay = ProjectProcess::Relay.new(results)
      children = ScriptedChildren.new(self, relay, limit:)
      ProjectProcess::ForkParent.new(runner, children, relay, ProjectProcess::ForkedWorks.new(runner:, folder:))
    end

    def script_run(script, id: 7, timeout_ms: 30_000) = sample_run(id, poka_yoke_ids: [script], timeout_ms:)
  end
end
