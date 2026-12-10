# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/monotonic_clock"
require_relative "door"
require_relative "run_input"

module PokaYokeMutation
  module LiveLogServer
    class Server
      GRACE = 2
      CLOCK = -> { SharedKernel::Generic::Processes::MonotonicClock.seconds }
      private_constant(:GRACE, :CLOCK)

      def initialize(listener, input, site, clock: CLOCK)
        @door = Door.new(listener, clock)
        @run = RunInput.new(input)
        @site = site
        @ending = nil
      end

      def run
        step until done?
        close
      end

      def step(seconds = wait)
        readable, writable = IO.select(watched, @door.writers, nil, seconds)
        Array(readable).each { |io| heard(io) }
        Array(writable).each(&:flush)
        @door.sweep(@site)
      end

      def wait
        @door.wait(@ending)
      end

      def done?
        @door.settled?(@ending)
      end

      def close
        @door.close
      end

      private def watched
        @door.readers(@ending ? [] : [@door, @run])
      end

      private def heard(ready)
        case ready
        when Connection then @site.hear(ready)
        when Door then @door.take
        else read_run
        end
      end

      private def read_run
        lines = @run.read
        lines ? lines.each { |line| @site.add(line) } : finish
      end

      private def finish
        @site.finish
        @ending = @door.now + GRACE
        @door.shut
      end
    end
  end
end
