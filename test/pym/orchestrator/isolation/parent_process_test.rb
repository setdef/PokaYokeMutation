# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "fileutils"
require "json"
require "pym/orchestrator/isolation"
require "tmpdir"

module PokaYokeMutation
  # What the orchestrator does when it stops the parent that forks, with a
  # stand-in for Process that records the kills, so the tests run the same on
  # every system.
  class ParentProcessTest < Minitest::Test
    Isolation = Orchestrator::Isolation
    private_constant(:Isolation)

    include IsolationStandIns

    parallelize_me!

    def ended_parent(process, folder)
      input, commands = IO.pipe
      results, output = IO.pipe
      [input, output].each(&:close)
      child = fake_child(process)
      Isolation::ParentProcess.new(child, Isolation::ParentPipes.new(commands:, results:), folder)
    end

    def stopped(process)
      folder = Dir.mktmpdir("pym-fork-")
      ended_parent(process, folder).stop
      folder
    end

    def saying(said, folder)
      child, results = scripted_child("puts(#{JSON.generate(said).inspect})")
      _, commands = IO.pipe
      pipes = Isolation::ParentPipes.new(commands:, results:)
      Isolation::ParentProcess.new(child, pipes, folder)
    end

    def awaited(said, errors = nil)
      # Not Dir.mktmpdir's block: ParentProcess#stop deletes the folder, and
      # before Ruby 4.1 the block's cleanup raises Errno::ENOENT for a folder
      # that is gone.
      folder = Dir.mktmpdir("pym-fork-")
      File.binwrite(Isolation::OutputFiles.new(folder).paths("parent").last, errors) if errors
      parent = saying(said, folder)
      assert_raises(SharedKernel::Protocol::RunMessages::Error, SharedKernel::Protocol::RunMessages::PokaYokesLoadError) { parent.await_ready(advice: "") }
    ensure
      parent&.stop
      FileUtils.rm_rf(folder) if folder
    end

    def given_to_an_ended_parent(errors = nil)
      folder = Dir.mktmpdir("pym-fork-")
      File.binwrite(Isolation::OutputFiles.new(folder).paths("parent").last, errors) if errors
      parent = ended_parent(FakeProcess.new, folder)
      assert_raises(SharedKernel::Protocol::RunMessages::Error) { parent.give(sample_run) }
    ensure
      parent&.stop
    end

    def test_a_parent_that_says_the_poka_yokes_raised_loading_raises_what_they_raised_and_the_end_of_its_standard_error
      error = awaited({ load_error: "NameError: Minitest" }, "first line\nlast line\n")

      assert_instance_of(SharedKernel::Protocol::RunMessages::PokaYokesLoadError, error)
      assert_equal(
        "The project's poka-yokes failed to load, so pym can't run red rabbits through them. " \
          "Loading them raised:\nNameError: Minitest\n" \
          "The end of the process's standard error:\nfirst line\nlast line",
        error.message
      )
    end

    def test_a_parent_that_says_the_poka_yokes_raised_loading_and_wrote_no_standard_error_raises_what_they_raised_alone
      error = awaited({ load_error: "NameError: Minitest" })

      assert_equal(
        "The project's poka-yokes failed to load, so pym can't run red rabbits through them. " \
          "Loading them raised:\nNameError: Minitest",
        error.message
      )
    end

    def test_a_parent_that_says_error_before_it_is_ready_raises_a_fault_of_this_gem_whatever_the_error_says
      error = awaited({ error: "NameError: Minitest" })

      assert_instance_of(SharedKernel::Protocol::RunMessages::Error, error)
      assert_includes(error.message, "NameError: Minitest")
    end

    def test_a_parent_that_says_something_else_before_it_is_ready_raises_what_it_said
      error = awaited({ red_rabbit: 7, message: nil })

      assert_includes(error.message, "and said #{JSON.parse(JSON.generate({ red_rabbit: 7, message: nil })).inspect}.")
    end

    def test_an_error_that_the_parent_raised_with_runs_in_flight_is_the_parents_with_the_end_of_its_standard_error
      folder = Dir.mktmpdir("pym-fork-")
      File.binwrite(Isolation::OutputFiles.new(folder).paths("parent").last, "last line\n")
      # As the parent wrote it when a signal interrupted a read.
      parent = saying({ error: "Errno::EINTR: Interrupted system call" }, folder)
      error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { parent.receive }

      assert_equal("The fork parent raised Errno::EINTR: Interrupted system call.\nlast line", error.message)
    ensure
      parent&.stop
    end

    def test_a_line_about_a_run_that_holds_an_error_is_the_runs
      said = { red_rabbit: 7, message: { error: "RuntimeError: boom" } }
      parent = saying(said, Dir.mktmpdir("pym-fork-"))

      assert_equal(JSON.parse(JSON.generate(said)), parent.receive)
    ensure
      parent&.stop
    end

    def test_giving_a_run_to_a_parent_that_ended_raises_an_error_that_says_so_with_the_end_of_its_standard_error
      error = given_to_an_ended_parent("first\nlast\n")

      assert_equal("The fork parent ended before it read what pym gave it to fork.\nfirst\nlast", error.message)
    end

    def test_giving_a_run_to_a_parent_that_ended_without_writing_standard_error_raises_an_error_that_says_so
      assert_equal("The fork parent ended before it read what pym gave it to fork.", given_to_an_ended_parent.message)
    end

    def test_stopping_the_parent_ends_what_the_projects_code_started_in_its_group
      process = FakeProcess.new
      stopped(process)

      assert_equal([*keeping, [:wait2, FakeProcess::PID, Process::WNOHANG], *rest_killed], process.calls)
    end

    def test_stopping_the_parent_deletes_its_folder
      folder = stopped(FakeProcess.new)

      refute_path_exists(folder)
    ensure
      FileUtils.remove_entry(folder, true) if folder
    end
  end
end
