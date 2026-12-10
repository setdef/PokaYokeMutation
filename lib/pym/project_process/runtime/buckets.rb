# frozen_string_literal: true

require_relative "poka_yoke_run"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class Buckets
        NO_POKA_YOKE_RUNNING = "The test runner adapter reported the end of a poka-yoke without reporting its start, " \
          "so pym can't tell which poka-yokes are each red rabbit's controls."
        private_constant(:NO_POKA_YOKE_RUNNING)

        def initialize
          @static = Set.new
          @runs = {}
          @current = nil
        end

        def static
          @static.dup
        end

        def poka_yokes
          @runs.transform_values(&:hits)
        end

        def loaded
          @runs.each_value.map(&:loads).reduce(Set.new, :merge)
        end

        def check_start(poka_yoke)
          # A runner adapter that reports out of order has a fault, and a hit
          # then has no bucket that is certainly its own, so this raises
          # instead of guessing.
          raise(overlap(poka_yoke)) if @current

          nil
        end

        def start(poka_yoke)
          @current = (@runs[poka_yoke] ||= PokaYokeRun.new)
          nil
        end

        def check_finish
          raise(NO_POKA_YOKE_RUNNING) unless @current

          nil
        end

        def finish
          @current = nil
        end

        def recorded?(ids)
          run = @current
          run ? run.recorded?(ids) : ids.all? { |id| @static.include?(id) }
        end

        def receive(message)
          message.is_a?(String) ? load_began(message) : record(message)
          nil
        end

        def record(ids)
          run = @current
          return run.record(ids, @static) if run

          @static.merge(ids)
          :static
        end

        def add_static(ids)
          @static.merge(ids)
          nil
        end

        def load_began(path)
          @current&.load_began(path)
          nil
        end

        private def overlap(poka_yoke)
          "The test runner adapter reported that #{poka_yoke.inspect} started while #{@runs.key(@current).inspect} " \
            "was still running, so pym can't tell which poka-yokes are each red rabbit's controls."
        end
      end
    end
  end
end
