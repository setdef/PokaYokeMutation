# frozen_string_literal: true

require_relative("fixtures/lean_ruby")
require_relative("support/child_processes")
require_relative("support/child_run")
require_relative("support/run_progress")
require_relative("support/throwaway_tests")
require_relative("test_helper")
require "tmpdir"

# Whether a child that a ChildRun waits for with a progress ends when the
# progress gives a reason, and whether the wait costs the test none of its
# bound. The test that runs the child with a bound is a class of its own,
# which the suite never runs.
class ChildRunProgressTest < Minitest::Test
  include ChildProcesses

  parallelize_me!

  # A progress that has a reason to end the child once the file at +path+
  # holds a byte, which the child writes once it has started, and none
  # before, however long a start takes.
  class EndsOnceStarted
    def initialize(path)
      @path = path
    end

    def reason
      "The child had started." if File.size?(@path)
    end
  end
  private_constant(:EndsOnceStarted)

  # What the programs below begin with: a lock on a file of the process's own,
  # which every system lets go as the process ends.
  LOCKS = "lock = File.open(ARGV.first + '.lock', 'w'); lock.flock(File::LOCK_EX); "
  # Adds a byte to the file at the path it is given, every 50 ms, for a
  # minute, which takes it far past each wait of the tests, though not for
  # good, so that a fault leaves nothing running for ever.
  KEEPS_MAKING = "#{LOCKS}1200.times { File.write(ARGV.first, '.', mode: 'a'); sleep(0.05) }".freeze
  # Writes the time the child began, in seconds since 1970, to the file at the
  # path it is given with ".began" after it, then adds a byte to the file at
  # the path itself, every 50 ms, for as many seconds as it is given as its
  # second argument, counted from that time. A child that takes long to start
  # works as long as one that starts at once.
  MAKES = "#{LOCKS}began = Time.now.to_f; File.write(ARGV.first + '.began', began.to_s); " \
    "until Time.now.to_f > began + ARGV[1].to_f; File.write(ARGV.first, '.', mode: 'a'); sleep(0.05); end".freeze
  # A bound below the time that the child works, which the wait for the child
  # is not charged for.
  BOUND_SECONDS = 5
  WORK_SECONDS = (BOUND_SECONDS + 1).to_s.freeze
  private_constant(:KEEPS_MAKING, :LOCKS, :MAKES, :BOUND_SECONDS, :WORK_SECONDS)

  # Writes down the time the wait ended, and what the child printed. A test's
  # body runs in an instance of a class of its own, which has no helper of this
  # class's.
  def self.stamp(folder, printed = "")
    File.write(File.join(folder, "pwd"), printed)
    File.write(File.join(folder, "finished"), Time.now.to_f.to_s)
  end

  def test_a_child_whose_progress_gives_a_reason_ends_and_the_wait_fails
    Dir.mktmpdir("pym-child-run-progress-") do |folder|
      path = File.join(folder, "beats")
      progress = EndsOnceStarted.new(path)
      error = assert_raises(ChildRun::Stalled) do
        ChildRun.capture3(*LeanRuby::COMMAND, "-e", KEEPS_MAKING, path, progress:)
      end

      assert_equal("The child had started.", error.message)
      assert_ended(path)
    end
  end

  def test_a_child_that_makes_files_passes_a_bound_that_a_test_has_less_than_it_takes
    Dir.mktmpdir("pym-child-run-progress-") do |folder|
      made = File.join(folder, "made")
      errors = errors_of_test(BOUND_SECONDS) do
        ChildRun.capture3(*LeanRuby::COMMAND, "-e", MAKES, made, WORK_SECONDS, progress: RunProgress.new([folder]))
        ChildRunProgressTest.stamp(folder)
      end

      assert_empty(errors)
      assert_ran_past_the_bound(folder, "made")
    end
  end

  def test_a_child_in_a_folder_runs_there_and_a_test_is_not_charged_for_its_wait
    Dir.mktmpdir("pym-child-run-progress-") do |folder|
      errors = errors_of_test(BOUND_SECONDS) do
        command = [*LeanRuby::COMMAND, "-e", "#{MAKES}; print(Dir.pwd)", "made", WORK_SECONDS]
        out, = ChildRun.capture3_in(folder, {}, command)

        ChildRunProgressTest.stamp(folder, out)
      end

      assert_equal([[], File.realpath(folder)], [errors, File.realpath(File.read(File.join(folder, "pwd")))])
      assert_ran_past_the_bound(folder, "made")
    end
  end

  # The child made bytes in the file +made+ of +folder+, and the wait ended
  # after the child had worked for longer than the test's bound.
  private def assert_ran_past_the_bound(folder, made)
    assert_predicate(File.size?(File.join(folder, made)), :itself, "The child never ran.")
    began = Float(File.read(File.join(folder, "#{made}.began")))
    finished = Float(File.read(File.join(folder, "finished")))

    assert_operator(finished, :>, began + BOUND_SECONDS, "The wait ended too soon.")
  end

  private def assert_ended(path)
    assert(ended_by_lock?(path), "The child outlived the wait.")
  end

  private def errors_of_test(seconds, &)
    ThrowawayTests.errors_of_body(seconds, &)
  end
end
