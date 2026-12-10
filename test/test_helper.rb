# frozen_string_literal: true

# SimpleCov starts before anything from lib loads, so it sees every line.
require "simplecov"

# What the suite measures.
SimpleCov.configure do
  # A deprecated SimpleCov setting raises instead of warning.
  deprecations(:raise)
  cover("lib/**/*.rb")
  cover("tasks/config_schema.rb")
  cover("tasks/critic_faults.rb")
  cover("tasks/critic_faults/*.rb")
  cover("tasks/doc_links.rb")
  cover("tasks/gate_impact.rb")
  cover("tasks/json_reader.rb")
  cover("tasks/language_constructs.rb")
  cover("tasks/markdown_readers.rb")
  cover("tasks/private_constant_docs.rb")
  cover("tasks/projects_bundle.rb")
  cover("tasks/ruby_doc_comments.rb")
  cover("tasks/shared/lint.rb")
end

# How it measures them, and what fails the run. One test file covers few of
# the files that the minimums count, so a run of one file always fails them.
# The Rake task of gate:impact, which runs the test file of MarkdownReaders by
# itself, sets COVERAGE=off for that run. tasks/test_files.rb, which every run
# of the whole suite loads, stops when COVERAGE is "off", so the suite always
# measures.
unless ENV["COVERAGE"] == "off"
  SimpleCov.start do
    enable_coverage(:branch)
    minimum_coverage(line: 100, branch: 100)
    coverage(:line) { minimum(100, per: :file) }
    coverage(:branch) { minimum(100, per: :file) }
    refuse_coverage_drop
    # A run's figure comes from that run only. SimpleCov otherwise merges the
    # results of earlier runs still inside its merge timeout, so a partial run
    # right after a full one passes the minimum.
    merging(false)
    # SimpleCov names a run after RSpec whenever RSpec has loaded, and the RSpec
    # adapter's tests load it into this suite's process.
    command_name("Unit Tests")
  end
end

# On Windows the gem's launcher calls Windows through the Fiddle that Ruby
# installs with itself, as a bundled gem from Ruby 4.0, which it loads from
# where Ruby installed it, and the orchestrator through the Fiddle of pym's
# Fledge app. The suite's bundle holds no Fiddle, so that no install builds
# one, and a Fiddle that Bundler built into a BUNDLE_PATH on Windows failed to
# load ("126: The specified module could not be found"), so the suite loads
# Ruby's own copy from where Ruby installed it, on every system, for the
# tests of the calls. Ruby warns once when a bundle loads a bundled gem that
# it doesn't hold, which this one doesn't on purpose.
$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))
# Before any other file of the gem, as in each of the gem's processes, so that
# the gem's constants are private in the suite's process too.
require "pym/namespace"

require "pym/launcher/ruby_fiddle"
require "pym/shared_kernel/generic/project_paths/listed_folder"

# Loads the Fiddle from inside the namespace, whose constants the gem keeps
# private.
module PokaYokeMutation
  Launcher::RubyFiddle.load
end

require "English"
require "concurrent/scheduled_task"
require "concurrent/timer_task"
require "delegate"
require "minitest/autorun"
require "tempfile"
require "timeout"
require "tmpdir"

# The system's temporary folder, under the name that Dir.glob lists it by,
# for Dir.tmpdir to give, and so Dir.mktmpdir and Tempfile, in the suite's
# process. On Windows one folder can have two names, the long one and an 8.3
# short one such as RUNNER~1, which CI's runners give the temporary folder.
# Dir.glob, which pym, Rails, and RSpec list files with, gives the long name,
# while File.realpath and File.expand_path keep the short one, so a test whose
# folder had the short name would compare two names of one file. pym's own
# ListedFolder works the name out, so that the suite and pym agree on it. A
# process that a test starts reads the TMPDIR that the test gives it, or else
# this process's, which RuboCop's ThreadSafety/EnvMutation keeps the suite from
# changing.
#
# Each module has a +tmpdir+ that gives +folder+ under the name that +listing+
# gives it, so that a test can give a stand-in for the listing. The module keeps
# the +listing+ it was made with, so that a test can call it with a stand-in for
# the glob.
class ListedTemporaryFolder < Module
  attr_reader :listing

  def initialize(folder, listing:)
    super()
    @listing = listing
    listed = listing.call(folder).freeze
    define_method(:tmpdir) { listed.dup }
  end
end

module PokaYokeMutation
  Dir.singleton_class.prepend(
    ListedTemporaryFolder.new(Dir.tmpdir, listing: SharedKernel::Generic::ProjectPaths::ListedFolder.method(:of))
  )
end

# On Windows, Ruby starts a child whose standard streams are redirected by
# pointing this process's descriptors 1 and 2 at the child's files until the
# child has started. A write to one of them from another thread, such as the
# dot that Minitest writes for each test, then lands in the child's output.
# The suite writes to copies of the descriptors, which no start moves.
$stdout = $stdout.dup.tap { |copy| copy.sync = true }
$stderr = $stderr.dup.tap { |copy| copy.sync = true }

# How long the disk has kept the tests' processes waiting, in seconds. A busy
# disk can hold every process that makes, syncs, or deletes a file for a
# minute or more. Such a process neither uses CPU nor changes a file, as one
# that has stopped does, but it is slow, and it goes on once the disk catches
# up. So a task writes a byte to a new file in +folder+, syncs it to the
# disk, and deletes it, half a second after its last write ended, and adds up
# the seconds that each write took, counting a write that still waits up to
# now. A sync waits as long as the syncs and deletions of other processes do,
# where a file made without one can pass straight through. The task writes on
# a thread of its own because a test that waits for the disk can't measure the
# wait while it waits.
class DiskWaits
  EVERY = 0.5
  WRITE = lambda do |folder|
    Tempfile.create("pym-disk-", folder) do |file|
      file.write(".")
      file.fsync
    end
  rescue SystemCallError
    nil
  end
  private_constant(:EVERY, :WRITE)

  # The seconds of the system's monotonic clock.
  MONOTONIC = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) }
  public_constant(:MONOTONIC)

  SUITE = Mutex.new
  private_constant(:SUITE)

  # The waits that every test of this process counts on, of the disk that
  # holds the system's temporary folder, where the tests make their files.
  # The first call starts the task that writes.
  def self.suite
    SUITE.synchronize { @suite ||= new(Dir.tmpdir).start }
  end

  # +wall+ gives the seconds that pass, and +write+ writes to the disk in a
  # folder, unless a test gives stand-ins.
  def initialize(folder, wall: MONOTONIC, write: WRITE)
    @folder = folder
    @wall = wall
    @write = write
    @lock = Mutex.new
    @done = 0.0
    @since = nil
  end

  # Starts the task that writes, and gives the waits.
  def start
    Concurrent::TimerTask.execute(execution_interval: EVERY, run_now: true) { write }
    self
  end

  # The seconds that the writes have waited, with the one that still waits.
  def seconds
    waited_at(@wall.call)
  end

  # The seconds on the wall, less those that the writes waited.
  def counted
    now = @wall.call
    now - waited_at(now)
  end

  # Writes once, and adds the seconds that the write took.
  def write
    began = @wall.call
    @lock.synchronize { @since = began }
    @write.call(@folder)
    ended = @wall.call
    @lock.synchronize do
      @done += ended - began
      @since = nil
    end
  end

  private def waited_at(now)
    @lock.synchronize { @done + (@since ? now - @since : 0.0) }
  end
end

# A bound on the time that each test may take, to prepend to
# Minitest::Test. A test past its bound fails with an error that names the
# bound, where a test that hung would stop the whole suite and say nothing of
# which test it was. The error is Timeout's own, which only a rescue of
# Exception catches, so the code under test can't take it for an error of its
# own; Minitest records it, and the test's teardown still runs.
#
# The count of seconds leaves out those in which the disk kept the tests
# waiting (see DiskWaits): a test that waits for a busy disk goes on once the
# disk catches up, where a test that hangs never does. The count also stops
# while the test waits for something that has a bound elsewhere (see
# TimeBound.unbounded), and, for a bound made with `begins`, it starts when
# that holds. A scheduled task raises the error in the test's thread, the way
# Timeout does, but one that a pause cancels and a resume schedules again,
# and one that finds that the disk's waits left the bound short of its
# seconds schedules again for the rest.
class TimeBound < Module
  # The bound on a test, and on each run that tests share.
  SECONDS = 60
  public_constant(:SECONDS)

  # The countdown of one bound, on the thread that makes it.
  class Clock
    POLL = 0.01
    RUNNING = :time_bound_clocks
    private_constant(:POLL, :RUNNING)

    def self.bounding(seconds, error, begins, waits)
      outer = running
      clock = new(seconds, error, begins, waits)
      Thread.current.thread_variable_set(RUNNING, [*outer, clock])
      yield
    ensure
      Thread.current.thread_variable_set(RUNNING, outer)
      clock&.finish
    end

    def self.stopped(&block)
      stopping = running.reverse.reduce(block) { |acc, elem| -> { elem.paused(&acc) } }
      stopping.call
    end

    def self.running
      Thread.current.thread_variable_get(RUNNING) || []
    end

    def initialize(seconds, error, begins, waits)
      @left = seconds
      @error = error
      @begins = begins
      @waits = waits
      @target = Thread.current
      @lock = Mutex.new
      @task = nil
      @since = nil
      @over = false
      @lock.synchronize { resume }
    end

    def paused
      @lock.synchronize { halt }
      yield
    ensure
      @lock.synchronize { resume }
    end

    def finish
      @lock.synchronize do
        @over = true
        @task&.cancel
      end
    end

    private def resume
      @begins ? look : count
    end

    private def halt
      @task&.cancel
      @left -= now - @since if @since
      @since = nil
    end

    private def look
      @task = Concurrent::ScheduledTask.execute(POLL) { @lock.synchronize { begin_if_ready } }
    end

    private def begin_if_ready
      return if @over || @since

      return look unless @begins.call

      @begins = nil
      count
    end

    private def count
      @since = now
      @task = Concurrent::ScheduledTask.execute([@left, 0].max) { @lock.synchronize { expire } }
    end

    private def expire
      return if !@since || @over

      halt
      @left.positive? ? count : @target.raise(@error)
    end

    private def now
      @waits.counted
    end
  end
  private_constant(:Clock)

  # Gives the value of the block, which fails with Timeout::Error and
  # `message` once `seconds` have passed in it, less the time spent in
  # unbounded and the seconds of `waits`, a DiskWaits, and counted from when
  # `begins`, a callable, returns true. The error that the block sees is
  # Timeout::ExitException, which Timeout turns to Timeout::Error where it
  # leaves the block.
  def self.limit(seconds, message, begins: nil, waits: DiskWaits.suite, &)
    error = Timeout::ExitException.new(message)
    Clock.bounding(seconds, error, begins, waits, &)
  rescue Timeout::ExitException => e
    raise(Timeout::Error, message) if e.equal?(error)

    raise
  end

  # Gives the value of the block, with the bounds of the current thread
  # stopped for as long as it takes. The block must have a bound of its own,
  # or it holds the thread for ever.
  def self.unbounded(&)
    Clock.stopped(&)
  end

  def initialize(seconds, begins: nil, waits: DiskWaits.suite)
    super()
    message = "The test ran past its bound of #{seconds} seconds."
    define_method(:run) { TimeBound.limit(seconds, message, begins:, waits:) { super() } }
  end
end

# Far more than the slowest test takes on any system, so that only a test
# that hangs reaches it, and short enough that a hang fails the test by name
# well inside the time that CI gives the whole suite.
Minitest::Test.prepend(TimeBound.new(TimeBound::SECONDS))

# Fails a test that can't test anything: one that takes arguments, which
# nothing passes it, or one that finishes with no assertion, which passes
# whatever the code does. Such a test is usually a helper that a name starting
# with +test_+ made into a test. A skipped test, and a test that fails, are
# left as they are. Only a test of this folder is judged: the sample tests that
# the tests of a test runner write and run are about a runner, not about the
# suite, and some of them assert nothing on purpose. A test's file is the path
# that Ruby loaded it by, which is relative to the working folder when the
# file was named that way, so the suite expands it before it compares.
module HonestTests
  FOLDER = File.join(__dir__.to_s, "")
  private_constant(:FOLDER)

  # The reporter of a run, with the failure added to the result of a test that
  # earns one.
  class Reporter < SimpleDelegator
    def initialize(reporter, klass)
      super(reporter)
      @klass = klass
    end

    def record(result)
      reason = reason_to_fail(result)
      result.failures << failure(result, reason) if reason
      super
    end

    # A failure at the test's own line, which the backtrace filter needs.
    private def failure(result, reason)
      Minitest::Assertion.new(reason).tap do |failure|
        failure.set_backtrace([@klass.instance_method(result.name).source_location.join(":")])
      end
    end

    private def reason_to_fail(result)
      if !@klass.instance_method(result.name).parameters.empty?
        "#{@klass}##{result.name} takes arguments, which nothing gives a test. Is it a helper?"
      elsif result.passed? && result.assertions.zero?
        "#{@klass}##{result.name} made no assertion, so it passes whatever the code does. Is it a helper?"
      end
    end
  end

  # Whether +file+, as a test's source location gives it, is in this folder.
  def self.judged?(file)
    !file.nil? && File.expand_path(file).start_with?(FOLDER)
  end

  def run(klass, method_name, reporter)
    ours = HonestTests.judged?(klass.instance_method(method_name).source_location&.first)
    super(klass, method_name, ours ? Reporter.new(reporter, klass) : reporter)
  end
end

Minitest::Runnable.singleton_class.prepend(HonestTests)

# Prints what stopped a run of tests: the exception that left Minitest.run,
# with its backtrace, and the tests that had started and not finished.
# Minitest passes SystemExit, signals, and NoMemoryError through a test's
# capture, and an exception in one of its parallel threads reaches the main
# thread. Such an exception leaves Minitest.run, and the process exits with
# status 1 and no summary. Ruby prints nothing for a SystemExit, so the run
# stops after its last dot with no word of why.
module StoppedRun
  # A reporter of a run that keeps the names of the tests that have started
  # and not yet been recorded.
  class Running < Minitest::AbstractReporter
    def initialize
      super
      @lock = Mutex.new
      @names = []
    end

    def prerecord(klass, name)
      @lock.synchronize { @names << "#{klass}##{name}" }
    end

    def record(result)
      @lock.synchronize { @names.delete("#{result.klass}##{result.name}") }
    end

    def names
      @lock.synchronize { @names.dup }
    end
  end

  # The tests of this process's run. Minitest.run runs once in each process.
  RUNNING = Running.new
  private_constant(:RUNNING)

  # Prepended to Minitest's singleton class. It prints in an ensure clause,
  # not a rescue, so the exception leaves Minitest.run as it did before, and
  # the run ends as it would have.
  module Run
    def run(...)
      finished = false
      super.tap { finished = true }
    ensure
      StoppedRun.report($ERROR_INFO, RUNNING.names, $stderr) unless finished
    end
  end

  # Minitest calls it as the run starts, before the first test.
  def self.minitest_plugin_init(_options)
    Minitest.reporter << RUNNING
  end

  # Writes +error+, which stopped a run while +names+ were running, to +io+.
  def self.report(error, names, io)
    running = names.empty? ? "No test was running." : "The tests that were running: #{names.join(', ')}."
    io.print(<<~TEXT, error.full_message(highlight: false))
      The run of the tests stopped at an exception that Minitest doesn't catch.
      #{running}
    TEXT
  end
end

Minitest.register_plugin(StoppedRun)
Minitest.singleton_class.prepend(StoppedRun::Run)

require "pym"
