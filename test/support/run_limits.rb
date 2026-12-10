# frozen_string_literal: true

require_relative("run_slots")
require "pym/orchestrator/configure/config"

module PokaYokeMutation
  # How much the tests that start whole runs of `pym verify` ask of the
  # computer at once. A computer with four processors does as much by default.
  # On a computer with many processors, a test for each of them and a process
  # for each of them in each run would start processes so slowly on Windows that
  # tests that take seconds alone would pass their bounds.
  module ::RunLimits
    # How many of those tests run at once, and how many processes each run
    # starts at once.
    AT_ONCE = 4
    private_constant(:AT_ONCE)

    # How long a run may go without making a file or changing one before a test
    # ends it, and the longest that a run that keeps making files may take. A
    # start of Ruby on a busy Windows computer takes up to 16 s, and a run
    # starts two before it makes its first file, so a run that is only slow
    # never goes as long as the first without a file. Only a run that
    # has stopped does, and the second ends a run that never stops making files.
    STALLED_SECONDS = 45
    CEILING_SECONDS = 600

    # How long a test waits for the processes of a run to end once it has ended
    # the run. The end reaches them in milliseconds of work, so only a fault
    # goes as long.
    ENDING_SECONDS = 30

    # The flag that gives each run that many processes at most.
    CONCURRENCY = ["--concurrency", [Orchestrator::Configure::Config.default_concurrency, AT_ONCE].min.to_s].freeze

    # Makes the tests of a class that prepends it wait for a slot.
    SLOTS = RunSlots.new(AT_ONCE)
    public_constant(:CONCURRENCY, :ENDING_SECONDS, :SLOTS, :STALLED_SECONDS, :CEILING_SECONDS)
  end
end
