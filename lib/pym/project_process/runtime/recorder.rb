# frozen_string_literal: true

require_relative "buckets"
require_relative "forks/child"
require_relative "forks/none"
require_relative "process_collector"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class Recorder
        def initialize(process_collector = ProcessCollector.new, forks = Forks::None)
          @lock = Mutex.new
          @buckets = Buckets.new
          @process_collector = process_collector
          @forks = forks
        end

        def static
          @lock.synchronize { @buckets.static }
        end

        def poka_yokes
          @lock.synchronize { @buckets.poka_yokes }
        end

        def loaded
          @lock.synchronize { @buckets.loaded }
        end

        def drain
          @lock.synchronize { drain_held }
        end

        def poka_yoke_started(poka_yoke)
          # The check comes first, so that a refused start leaves the held hits
          # undrained. A hit sent from another Ractor before this poka-yoke
          # started lands in the static bucket, not in this poka-yoke's.
          @lock.synchronize do
            @buckets.check_start(poka_yoke)
            drain_held
            @buckets.start(poka_yoke)
          end
        end

        def poka_yoke_finished(_result)
          @lock.synchronize do
            @buckets.check_finish
            drain_held
            @buckets.finish
          end
        end

        def record(ids)
          # Read without the lock: under the GVL, Set#include? and Hash#[]
          # never see another thread's change half made, and recorded? reads
          # the current bucket once. A stale false only sends this to the
          # lock, where record merges the IDs again, and a stale true is for
          # IDs that the bucket already held.
          return if @buckets.recorded?(ids)

          @lock.synchronize { @forks.recorded(ids, @buckets.record(ids)) }
        end

        def load_began(path)
          @lock.synchronize do
            @buckets.load_began(path)
            @forks.load_began(path)
          end
        end

        def record_forks(forks)
          @lock.synchronize { @forks = forks }
          nil
        end

        def fork_path
          @lock.synchronize { @forks.path }
        end

        def forked(path)
          record_forks(Forks::Child.new(path))
        end

        private def drain_held
          @process_collector.drain.each { |message| @buckets.receive(message) }
          @forks.drain(@buckets)
        end
      end
    end
  end
end
