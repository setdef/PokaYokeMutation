# frozen_string_literal: true

require_relative("../../../../fixtures/pym_paths")
require_relative("../../../../support/isolation_stand_ins")
require_relative("../../../../support/locked_gems")
require "pym/shared_kernel/generic/processes/timer"
require "rbconfig"

module PokaYokeMutation
  # The keeper that holds a process group's ID: the file of the gem that
  # /bin/sh runs, how it is started, and what a real one does.
  class KeeperTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    ProcessGroup = SharedKernel::Generic::Processes::ProcessGroup
    KEEPER_FILE = File.expand_path("../../../../../lib/pym/shared_kernel/generic/processes/keeper.sh", __dir__)
    SWEEP_FILE = File.expand_path("../../../../../lib/pym/shared_kernel/generic/processes/sweep.rb", __dir__)
    # An environment that unsets one variable and sets another, as a caller
    # gives the keeper's.
    ENVIRONMENT = { PYM_KEEPER_TEST_UNSET: nil, PYM_KEEPER_TEST_SET: "1" }.transform_keys(&:to_s).freeze
    private_constant(:ProcessGroup, :KEEPER_FILE, :SWEEP_FILE, :ENVIRONMENT)

    # The keeper is a file of the gem, which /bin/sh runs, so that no text goes
    # to a shell to parse (CONTRIBUTING.md, Security).
    def test_a_keeper_is_the_shell_started_with_the_path_of_a_file_of_the_gem_and_the_lifeline_as_its_input
      process = FakeProcess.new
      ProcessGroup::Grouped.keep(ENVIRONMENT, process)
      environment, command, script, options = process.keeper_spawns.first

      assert_equal([ENVIRONMENT, "/bin/sh", KEEPER_FILE], [environment, command, script])
      assert_equal([true, :close, :close, true], options.values_at(:pgroup, :out, :err, :close_others))
      assert_kind_of(IO, options[:in])
    end

    # Where a fork can escape a kill of its group, the keeper runs the sweep
    # of its group once its input ends, with Ruby, which can leave the group,
    # with nothing from RUBYOPT or RubyGems loaded.
    def test_a_keeper_that_sweeps_its_group_is_given_the_command_of_the_sweep
      process = FakeProcess.new
      ProcessGroup::Swept.keep(ENVIRONMENT, process)
      environment, *command, options = process.keeper_spawns.first
      program = "module PokaYokeMutation; SharedKernel::Generic::Processes::Sweep.own_group; end"
      sweep = [RbConfig.ruby, "--disable=gems,rubyopt", "-r", SWEEP_FILE, "-e", program]

      assert_equal([ENVIRONMENT, ["/bin/sh", KEEPER_FILE, *sweep]], [environment, command])
      assert(options[:pgroup], "The keeper doesn't lead a group of its own.")
    end

    def test_the_gem_ships_the_file_of_the_keeper
      spec = Gem::Specification.load(File.expand_path("../../../../../pym.gemspec", __dir__))

      assert_includes(spec.files, "lib/pym/shared_kernel/generic/processes/keeper.sh")
      assert(File.file?(KEEPER_FILE), "The keeper's file is missing.")
    end

    # Where the system has groups, a keeper keeps the group until the process
    # that kept it ends, and then kills it. Where it has none, nothing is kept,
    # so nothing is killed once that process ends.
    def test_a_keeper_keeps_its_group_until_the_process_that_kept_it_ends_and_then_kills_it
      assert_group_kept_until_its_holder_ends(*keeper_watched)
    end

    # A keeper whose sweep can't start, as when the Ruby that started it is
    # gone, kills its group itself.
    def test_a_keeper_whose_sweep_cant_start_kills_its_group_itself
      assert_group_kept_until_its_holder_ends(*keeper_watched(MISSING_SWEEP))
    end

    # Keeps a group, starts a process in it, says the process's ID and the
    # group's, and runs on. Where the system has no groups, the group's ID is
    # the process's.
    HOLDER = <<~RUBY.freeze
      require "pym/shared_kernel/generic/processes/kept_group"
      group = module PokaYokeMutation; SharedKernel::Generic::Processes::KeptGroup.new({}); end
      keeper = group.id
      process = Process.spawn(*#{LeanRuby::COMMAND.inspect}, "-e", "sleep(60)", **group.spawn_options)
      $stdout.puts("\#{process} \#{keeper || process}")
      $stdout.flush
      sleep
    RUBY
    # The same, with a keeper given a sweep that doesn't exist, where the
    # system has groups.
    MISSING_SWEEP = HOLDER.sub(<<~KEPT, <<~RUBY)
      group = module PokaYokeMutation; SharedKernel::Generic::Processes::KeptGroup.new({}); end
      keeper = group.id
      process = Process.spawn(*#{LeanRuby::COMMAND.inspect}, "-e", "sleep(60)", **group.spawn_options)
    KEPT
      groups = module PokaYokeMutation; SharedKernel::Generic::Processes::ProcessGroup; end
      missing = File.join(Dir.pwd, "no-such-sweep")
      keeper = groups::Grouped.keep({}, Process, [missing]) unless groups::SYSTEM == groups::Single
      process = Process.spawn(*#{LeanRuby::COMMAND.inspect}, "-e", "sleep(60)", **groups::SYSTEM.spawn_options(keeper || true))
    RUBY
    private_constant(:HOLDER, :MISSING_SWEEP)

    # A group that a keeper holds ends once its holder does, so the wait for
    # that ends on the event. Where the system has no groups, no keeper exists
    # to end anything, so the check is of the group's ID: it is the process's.
    private def assert_group_kept_until_its_holder_ends(kept, held, ended)
      grouped = ProcessGroup::SYSTEM != ProcessGroup::Single

      assert(kept, "The keeper killed its group while the process that kept it ran.")
      assert_equal(grouped, held, "The system's groups and its keepers disagree.")
      assert_equal(grouped, ended, "The group's end didn't follow its holder's.")
    end

    private def keeper_watched(script = HOLDER)
      holder, (member, group), reader = holder_of_a_group(script)
      held = group != member
      kept = !group_ended?(group, 0.2)
      end_process(holder)
      holder = nil
      [kept, held, group_ended?(group, held ? 20 : 0)]
    ensure
      end_process(holder)
      end_process(member)
      reader&.close
    end

    private def holder_of_a_group(script)
      reader, writer = IO.pipe
      environment = LockedGems.environment
      holder = Process.spawn(environment, *PymPaths::LEAN_RUBY, "-e", script, out: writer)
      writer.close
      [holder, reader.gets.split.map { |id| Integer(id) }, reader]
    end

    private def end_process(pid)
      return unless pid

      Process.kill(:KILL, pid)
      Process.wait(pid)
    rescue Errno::ESRCH, Errno::ECHILD
      nil
    end

    private def group_ended?(group, seconds)
      deadline = SharedKernel::Generic::Processes::Timer.now + seconds
      loop do
        Process.kill(0, ProcessGroup::SYSTEM.target(group))
        return false if SharedKernel::Generic::Processes::Timer.now > deadline

        sleep(0.01)
      end
    rescue Errno::ESRCH, Errno::EPERM
      # macOS refuses a signal to a group whose members have all ended and
      # wait to be reaped, with EPERM.
      true
    end
  end
end
