# frozen_string_literal: true

require_relative "collector"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class ProcessCollector
        SECOND_GREEN_RABBIT_TEST = "The isolation adapter readied a green rabbit test twice in one process, so the " \
          "hits sent to the first collector would be lost."
        private_constant(:SECOND_GREEN_RABBIT_TEST)

        def initialize
          @collector = nil
          @green_rabbit_test = nil
        end

        def use(collector)
          @collector = collector
          nil
        end

        def green_rabbit_test_started(collector, pid = Process.pid)
          # A forked child inherits this object, and starts its own green rabbit
          # test.
          raise(SECOND_GREEN_RABBIT_TEST) if @green_rabbit_test == pid

          @green_rabbit_test = pid
          use(collector)
        end

        def unstarted
          @collector&.unstarted
        end

        def drain
          @collector&.drain || []
        end
      end
    end
  end
end
