# frozen_string_literal: true

require_relative("../support/project_side_stand_ins")
require "pym/project_process"
require "pym/project_process/ahead"
require "pym/project_process/fork_parent"
require "pym/project_process/fresh"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # What the code in a project process does, with stand-ins for what would
  # fork, end the process, or load the project, so each part runs in this
  # process on every system: the forking, a forked child's run, and the entry
  # point.
  class ProjectSideTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns
    include ProjectSideStandIns

    def kinds(text)
      text.lines.map { |line| JSON.parse(line).keys.first }
    end

    def forking(process)
      ProjectProcess::Forking.new(nil, SharedKernel::Generic::Processes::Host.new(process:, system: SharedKernel::Generic::Processes::ProcessGroup::Grouped))
    end

    # The keeper of the child's group starts before the fork, so the child is
    # never without one. The child's own setpgid may run after a KILL, which
    # then misses it, so the parent puts the child in the group too.
    def test_forking_forks_a_child_with_a_pipe_of_its_own_into_the_group_of_a_keeper_started_first
      process = FakeProcess.new
      child, reader = forking(process).start(nil)
      calls = [%i[spawn keeper], [:fork], [:setpgid, FakeProcess::PID, FakeProcess::KEEPER]]

      assert_equal([FakeProcess::PID, calls], [child.pid, process.calls])
      assert_kind_of(IO, reader)
    ensure
      reader&.close
    end

    def test_forking_starts_the_keeper_of_the_childs_group_in_the_environment_of_every_process_that_pym_starts
      process = FakeProcess.new
      _, reader = forking(process).start(nil)

      assert_equal([SharedKernel::Protocol::ChildEnvironment.with], process.keeper_spawns.map(&:first))
    ensure
      reader&.close
    end

    def test_forking_a_child_that_has_ended_already_is_no_error
      [Errno::ESRCH, Errno::EACCES, Errno::EPERM].each do |error|
        process = FakeProcess.new(setpgid_error: error)
        child, reader = forking(process).start(nil)

        assert_equal(FakeProcess::PID, child.pid)
        reader.close
      end
    end

    def test_forking_gives_a_pipe_for_each_childs_standard_error
      process = FakeProcess.new
      _, reader, errors = forking(process).start(nil)

      assert_kind_of(SharedKernel::Generic::Processes::OutputPipe, errors)
      assert_equal("", errors.tail)
    ensure
      reader&.close
      errors&.close
    end

    def test_a_runtime_red_rabbit_test_makes_its_red_rabbit_active_and_writes_each_poka_yoke
      runner = Runner.new
      runtime = ProjectSideStandIns::Runtime.new
      writer = StringIO.new
      ProjectProcess::RuntimeRedRabbitTest.new(runner, sample_run(9), runtime).call(ProjectProcess::RunReport.new(writer))

      assert_equal([9, [[:run, ["SampleTest#test_value"], true]]], [runtime.active, runner.calls])
      assert_equal(%w[started finished], kinds(writer.string))
    end

    def refusal(argv)
      assert_raises(ArgumentError) { ProjectProcess.main(argv, Loader.new) }
        .message
    end

    def test_the_entry_point_empties_argv_installs_the_loader_and_its_templates_starts_its_watch_and_runs_its_mode
      argv = %w[fresh /cache minitest {} 0.run 0.results]
      loader = Loader.new

      assert_equal(:called, ProjectProcess.main(argv, loader, { fresh: -> { Mode } }.transform_keys(&:to_s)))
      assert_equal([[], "/cache", "/cache", true], [argv, loader.installed, loader.hooked, loader.watched])
    end

    def test_the_entry_point_refuses_a_mode_or_a_test_runner_it_does_not_know
      assert_raises(ArgumentError) { ProjectProcess.main(%w[pool /cache minitest {}], Loader.new) }
      assert_raises(ArgumentError) { ProjectProcess.main(%w[fresh /cache cucumber {}], Loader.new) }
    end

    def test_the_entry_point_checks_the_mode_and_the_test_runner_before_it_reads_the_options
      assert_equal('No project process has the mode "pool".', refusal(%w[pool /cache minitest {garbled]))
      assert_equal('No test runner is named "cucumber".', refusal(%w[fresh /cache cucumber {garbled]))
    end

    def test_the_entry_point_refuses_options_that_are_no_json_object_and_names_them
      assert_equal(
        %(The test runner's options, "{garbled", aren't a JSON object.),
        refusal(%w[fresh /cache minitest {garbled])
      )
      assert_equal(%(The test runner's options, "[1]", aren't a JSON object.), refusal(%w[fresh /cache minitest [1]]))
      assert_equal("The test runner's options, nil, aren't a JSON object.", refusal(%w[fresh /cache minitest]))
    end

    def test_the_modes_build_from_their_arguments
      reader, writer = IO.pipe
      words = ["1", writer.fileno.to_s, Dir.tmpdir]
      parent = ProjectProcess::ForkParent.build(Runner.new, words, FakeProcess.new)
      fresh = ProjectProcess::Fresh.build(Runner.new, %w[0.run 0.results])

      assert_kind_of(ProjectProcess::ForkParent, parent)
      assert_kind_of(ProjectProcess::Fresh, fresh)
    ensure
      [reader, writer].each { |io| io&.close }
    end

    def test_the_parent_keeps_its_pipe_for_results_from_every_program_it_runs_and_every_process_it_forks
      # As spawn hands the descriptor over: without close-on-exec.
      reader, writer = IO.pipe
      writer.close_on_exec = false
      process = FakeProcess.new
      ProjectProcess::ForkParent.build(Runner.new, ["1", writer.fileno.to_s, Dir.tmpdir], process)

      assert_predicate(writer, :close_on_exec?)
      assert_kind_of(SharedKernel::Generic::Processes::ParentOnly, process.singleton_class.ancestors.first)
    ensure
      [reader, writer].each { |io| io&.close }
    end
  end
end
