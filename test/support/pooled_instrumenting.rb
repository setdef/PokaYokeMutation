# frozen_string_literal: true

require_relative("../test_helper")
require_relative("running_syntax")
require "pym/orchestrator/language_constructs/instrumenter"

module PokaYokeMutation
  # Instruments for the site tests, and checks that a pool of parse workers
  # gives the result that this process gives, so that the site tests' corpus
  # proves the two ways of parsing the plain red rabbits alike.
  module ::PooledInstrumenting
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:Instrumenter)

    # One pool for every test, so that its workers start once, and with a
    # work per worker of 1 byte, so that it parses even the smallest file.
    POOL = Instrumenter::Parsing::Pool.new(2, RunningSyntax::SYNTAX, 1)
    # A pool of one parses every plain red rabbit in this process.
    ALONE = Instrumenter::Parsing::Pool.new(1, RunningSyntax::SYNTAX)
    # The pool serves one file at a time, and the site tests run in threads.
    LOCK = Mutex.new
    private_constant(:ALONE, :LOCK, :POOL)

    # No worker of the pool outlives the tests.
    Minitest.after_run { POOL.stop }

    def instrumented(source, red_rabbits)
      alone = Instrumenter.new(source, ALONE).instrument(red_rabbits)
      pooled = LOCK.synchronize { Instrumenter.new(source, POOL).instrument(red_rabbits) }

      assert_equal(alone, pooled, "A pool of parse workers gives another result.")
      alone
    end
  end
end
