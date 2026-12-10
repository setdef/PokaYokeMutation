# frozen_string_literal: true

require_relative("../../support/isolation_stand_ins")
require_relative("../../support/project_side_stand_ins")
require_relative("../../support/scripted_children")
require "pym/project_process/fork_parent"
require "tmpdir"

module PokaYokeMutation
  # The loop of the parent that forks, in this process, with a stand-in for the
  # forking that starts a real Ruby process for each run, so the loop runs on
  # every system.
  class ForkParentTest < Minitest::Test
    include IsolationStandIns

    parallelize_me!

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
    private_constant(:Runner)

    def served(runs, lines: 0, runner: Runner.new)
      Dir.mktmpdir do |folder|
        path = File.join(folder, "results")
        File.write(path, "")
        input = feeder(runs, path, lines)
        finisher = ProjectSideStandIns::Finisher.new
        File.open(path, "w") { |results| parent(runner, results, folder).call(input, finisher) }
        input.close
        [File.foreach(path).map { |line| JSON.parse(line, symbolize_names: true) }, finisher.code]
      end
    end

    def feeder(runs, path, lines)
      commands = runs.sum("") { |run| "#{run.to_json}\n" }
      # Once the test has ended, the file is gone, and the feeder ends too.
      wait = "sleep(0.01) until !File.exist?(#{path.inspect}) || File.readlines(#{path.inspect}).size >= #{lines}"
      pid, input = scripted("$stdout.sync = true; print(#{commands.inspect}); #{wait}")
      Process.detach(pid)
      input
    end

    def parent(runner, results, folder)
      relay = ProjectProcess::Relay.new(results)
      children = ScriptedChildren.new(self, relay)
      ProjectProcess::ForkParent.new(runner, children, relay, folder)
    end

    def script_run(script, timeout_ms: 30_000) = sample_run(7, poka_yoke_ids: [script], timeout_ms:)

    def green_rabbit_test = SharedKernel::Protocol::RunMessages::GreenRabbitTest.within(5)

    # The orchestrator never learns a child's process ID, so it can't kill a
    # group by an ID that may have gone to another group by then.
    def test_the_parent_says_it_is_ready_and_never_which_process_runs_a_run
      lines, = served([script_run("exit!(0)")], lines: 2)

      assert_equal({ ready: true }, lines.first)
      assert_equal(%i[red_rabbit exited], lines[1].keys)
    end

    def test_the_parent_forks_a_child_for_the_green_rabbit_test_and_relays_its_lines_under_its_own_key
      lines, = served([green_rabbit_test], lines: 2)

      assert_equal(%i[green_rabbit_test exited], lines[1].keys)
      assert_equal([true, 0], [lines.dig(1, :green_rabbit_test), lines.dig(1, :exited, :exit_status)])
    end

    def test_the_parent_gives_the_green_rabbit_test_and_a_run_that_come_together_a_child_each
      lines, = served([green_rabbit_test, script_run("exit!(3)")], lines: 3)
      exits = lines.filter_map { |line| [line.keys.first, line.dig(:exited, :exit_status)] if line[:exited] }

      assert_equal([[:green_rabbit_test, 0], [:red_rabbit, 3]], exits.sort_by(&:first))
    end

    def test_the_parent_relays_each_line_a_child_writes_and_how_it_ended
      lines, code = served([script_run("$stdout.sync = true; puts('{\"ended\":true}'); exit!(3)")], lines: 3)

      assert_equal({ red_rabbit: 7, message: { ended: true } }, lines[1])
      assert_equal(
        [3, false, "the child's standard error\n"],
        lines.dig(2, :exited).values_at(:exit_status, :timed_out, :errors)
      )
      assert_equal([{ ended: true }, 0], [lines.last, code])
    end

    def test_the_parent_kills_a_child_past_its_time_limit
      # The limit starts with the run's first test.
      lines, = served([script_run("$stdout.sync = true; puts('{\"started\":{}}'); sleep", timeout_ms: 300)], lines: 3)

      assert(lines.dig(2, :exited, :timed_out))
    end

    def test_the_parent_ends_a_child_still_running_when_the_runs_stop_coming
      lines, code = served([script_run("sleep")])

      assert_equal([[{ ended: true }], 0], [lines.drop(1), code])
    end

    def test_a_parent_whose_poka_yokes_raise_while_they_load_says_so_before_it_ends
      raised = NameError.new("uninitialized constant Minitest")
      lines, code = served([], runner: Runner.new(raised))

      said = "NameError: uninitialized constant Minitest"

      assert_equal([[{ load_error: said }, { error: said, backtrace: raised.backtrace }], 1], [lines, code])
    end

    def test_a_parent_whose_poka_yokes_cant_run_here_says_why_and_not_that_they_failed_to_load
      raised = SharedKernel::Generic::UnsupportedError.new("The test class ShopTest can't run here.")
      lines, code = served([], runner: Runner.new(raised))

      error = { error: "#{raised.class}: #{raised.message}", backtrace: raised.backtrace }

      assert_equal([[{ unsupported: raised.message }, error], 1], [lines, code])
    end

    def test_a_parent_that_raises_says_where_in_the_backtrace_of_what_it_raised
      raised = RuntimeError.new("broken")
      lines, = served([], runner: Runner.new(raised))

      assert_equal(raised.backtrace, lines.last[:backtrace])
      assert_operator(raised.backtrace.size, :>, 0)
    end

    def test_a_parent_whose_poka_yokes_exit_while_they_load_says_so_before_it_ends
      raised = SystemExit.new(1, "abort")
      lines, code = served([], runner: Runner.new(raised))

      assert_equal(
        [[{ load_error: "SystemExit: abort" }, { error: "SystemExit: abort", backtrace: raised.backtrace }], 1],
        [lines, code]
      )
    end

    def test_a_parent_that_fails_after_the_poka_yokes_loaded_says_error_and_not_that_they_failed_to_load
      lines, code = served([], runner: Runner.new(poka_yokes: [Object.new]))

      assert_equal([%i[ready error], 1], [lines.map { |line| line.keys.first }, code])
    end

    def test_the_parent_gives_its_children_nothing_on_standard_input
      input, commands = IO.pipe
      commands.close
      finisher = ProjectSideStandIns::Finisher.new
      File.open(File::NULL, "w") { |null| parent(Runner.new, null, Dir.tmpdir).call(input, finisher) }

      refute_predicate(input.stat, :pipe?)
    ensure
      input&.close
    end
  end
end
