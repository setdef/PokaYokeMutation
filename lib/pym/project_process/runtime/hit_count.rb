# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class HitCount
        class Reached < StandardError
        end

        def initialize(process = Process)
          @process = process
          @count = 0
          @pid = nil
        end

        attr_reader :count

        def restart
          @count = 0
          @pid = @process.pid
          nil
        end

        def ran(limit)
          count = (@count += 1)
          # A process that a poka-yoke forks carries the count on, and raising there would fail
          # the poka-yoke with a failure that the red rabbit test can't tell from a rejection, so
          # only the process that made the red rabbit active raises.
          return if count <= limit || @process.pid != @pid

          raise(Reached, "The red rabbit's code ran more than #{limit} times, its hit limit.")
        end

        def reached?(limit)
          @count > limit
        end

        # @dynamic count
      end
    end
  end
end
