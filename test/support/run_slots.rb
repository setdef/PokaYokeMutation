# frozen_string_literal: true

require_relative("../test_helper")
require "concurrent/atomic/semaphore"

# A limit on how many of the tests of the classes that prepend it run at
# once, which holds the others back until a slot is free. A test waits
# before its bound starts, so the wait costs it none of its bound.
#
# Each test that starts a whole `pym verify` starts the processes of its
# verification, one for each red rabbit test and more beside them, and each of those
# starts a Ruby that loads the project. Windows starts a process slower the
# more start at once, so tests that all start at once each wait on the
# others' starts, and the more that wait, the longer each test takes, until
# a test that takes seconds alone passes its bound. A test that has a slot
# takes about as long as it does alone, whatever the number of tests that
# wait for one.
class RunSlots < Module
  def initialize(count)
    super()
    slots = Concurrent::Semaphore.new(count)
    define_method(:run) { slots.acquire { super() } }
  end
end
