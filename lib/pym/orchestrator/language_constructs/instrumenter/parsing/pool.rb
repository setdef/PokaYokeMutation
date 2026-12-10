# frozen_string_literal: true

require_relative "batch"
require_relative "work"
require_relative "worker_command"
require_relative "worker_set"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Parsing
          class Pool
            WORK_PER_WORKER = 40_000_000
            public_constant(:WORK_PER_WORKER)

            def initialize(
              concurrency, syntax, work_per_worker = WORK_PER_WORKER, command = WorkerCommand.build(syntax)
            )
              @concurrency = concurrency
              @syntax = syntax
              @work_per_worker = work_per_worker
              @workers = WorkerSet.new(command)
            end

            attr_reader :syntax

            def open
              yield(self)
            ensure
              stop
            end

            def valid(source, plains)
              work = Work.new(source, plains)
              # A file's work is its size in bytes times its plain red rabbits.
              # One process parsed 27 to 60 million bytes of work a second with
              # Ruby 4.0.10 and Prism 2.1.0, and 2 workers, each with its share
              # in one line, beat one process on Linux and Windows for every
              # file measured, the smallest of them with 108 million bytes of
              # work, so WORK_PER_WORKER is 40 million.
              count = work.workers(@concurrency, @work_per_worker)
              (count < 2) ? work.valid_here(@syntax) : checked(source, work.shares(count))
            end

            def stop
              @workers.stop
            end

            private def checked(source, shares)
              Batch.new(source, shares, @workers.first(shares.size), @syntax).run
            rescue
              stop
              raise
            end

            # @dynamic syntax
          end
        end
      end
    end
  end
end
