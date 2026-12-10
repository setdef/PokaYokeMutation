# frozen_string_literal: true

require_relative "../test_helper"

# Classes of tests that a test makes to see how a run of tests behaves, such
# as one that hangs or leaks a process. Minitest runs every class that
# inherits from Minitest::Test, so each class is taken out of the classes it
# runs, and the test that made it runs it, once, itself.
module ThrowawayTests
  # The class that +definition+ defines, as the body of Class.new does.
  def self.class_of(&)
    Class.new(Minitest::Test, &).tap { |tests| Minitest::Runnable.runnables.delete(tests) }
  end

  # A class whose one test, named +name+, runs +body+ with a bound of
  # +seconds+ (see TimeBound), which counts from when +begins+ holds and
  # leaves out the seconds of +waits+.
  def self.bounded(seconds, name, begins: nil, waits: DiskWaits.suite, &body)
    class_of do
      prepend(TimeBound.new(seconds, begins:, waits:))

      define_method(name, &body)
    end
  end

  # What a run of the test +name+ of +tests+ fails with, as each failure's
  # message.
  def self.errors_of(tests, name)
    tests.new(name).run.failures.map { |failure| failure.error.message }
  end

  # What a run of +body+ as a test of its own, with a bound of +seconds+,
  # fails with.
  def self.errors_of_body(seconds, **, &)
    errors_of(bounded(seconds, :test_runs_the_body, **, &), :test_runs_the_body)
  end
end
