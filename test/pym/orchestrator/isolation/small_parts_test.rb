# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/command"
require "pym/project_process/finisher"
require "pym/project_process/runtime"
require "pym/shared_kernel/generic/processes/ending"
require "pym/shared_kernel/protocol/run_messages/exited"

module PokaYokeMutation
  # The small parts that the isolation adapters share: the finisher, a
  # process's ending, and the command and environment of a project process.
  # timer_test.rb checks the timer.
  class SmallPartsTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    Status = Data.define(:exitstatus, :termsig)
    private_constant(:Status)

    # A report whose conclude runs the block and returns +code+.
    class Report
      def initialize(code)
        @code = code
      end

      def conclude
        yield
        @code
      end
    end
    private_constant(:Report)

    def ended(exitstatus, termsig = nil, timed_out: false)
      SharedKernel::Generic::Processes::Ending.of(Status.new(exitstatus:, termsig:), timed_out:, duration_ms: 1.5)
    end

    def test_the_finisher_ends_the_process_with_the_status_the_report_gives
      process = FakeProcess.new
      ran = false
      ProjectProcess::Finisher.new(process).call(Report.new(0)) { ran = true }

      assert_equal([true, [[:exit!, 0]]], [ran, process.calls])
    end

    def test_the_finisher_ends_the_process_with_status_one_when_the_report_lets_an_exception_through
      process = FakeProcess.new

      assert_raises(Interrupt) { ProjectProcess::Finisher.new(process).call(Report.new(0)) { raise(Interrupt) } }
      assert_equal([[:exit!, 1]], process.calls)
    end

    def test_an_ending_reads_an_exit_status
      ending = ended(3)

      assert_equal(
        [3, nil, "exited with status 3", false],
        [ending.exit_status, ending.signal, ending.description, ending.clean?]
      )
    end

    def test_an_ending_reads_a_signal
      ending = ended(nil, 9, timed_out: true)

      assert_equal(
        [nil, "KILL", "was ended by signal KILL", true],
        [ending.exit_status, ending.signal, ending.description, ending.timed_out]
      )
    end

    def test_an_ending_with_status_zero_is_clean_and_crosses_a_pipe
      exited = SharedKernel::Protocol::RunMessages::Exited
      ending = ended(0)

      assert_predicate(ending, :clean?)
      assert_equal(ending, exited.from_json(exited.of(ending).to_json).ending)
    end

    def test_the_command_starts_the_entry_point_with_the_arguments_after_its_options
      argv = Orchestrator::Isolation::Command.for("/opt/ruby", "fresh", "/cache", "minitest", "0.run", "0.results")
      entry = File.expand_path("../../../../lib/pym/project_process.rb", __dir__)
      program = "module PokaYokeMutation; ProjectProcess.main; end"

      assert_equal(["/opt/ruby", "-r", entry, "-e", program, "--"], argv.first(6))
      assert_equal(%w[fresh /cache minitest 0.run 0.results], argv.drop(6))
      assert_path_exists(Orchestrator::Isolation::Command::ENTRY)
    end

    def test_the_environment_names_the_active_red_rabbit_and_the_slot_or_unsets_them_and_unsets_the_dashboard_key
      active = SharedKernel::Protocol::ActiveRedRabbitVariable::NAME
      worker = SharedKernel::Protocol::WorkerVariable::NAME

      child = SharedKernel::Protocol::ChildEnvironment

      assert_equal(child.with(active => "7", worker => "2"), Orchestrator::Isolation::Command.environment(7, slot: 2))
      assert_equal(child.with(active => nil, worker => "0"), Orchestrator::Isolation::Command.environment(slot: 0))
      assert_equal(child.with(active => nil, worker => nil), Orchestrator::Isolation::Command.environment)
    end
  end
end
