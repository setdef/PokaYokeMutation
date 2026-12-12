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
end
