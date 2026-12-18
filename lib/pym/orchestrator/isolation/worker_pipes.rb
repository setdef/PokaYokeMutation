# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class WorkerPipes
        def initialize(release, output, rings)
          @release = release
          @output = output
          @rings = rings
        end

        def outputs
          [*@output.outputs, *@rings.outputs]
        end

        def copy(ready)
          @output.take(ready) { nil }
          @rings.take(ready) { nil }
          nil
        end

        def take(ready, &)
          @output.take(ready, &)
          @rings.take(ready) { nil }
          nil
        end

        def release(line)
          # Each red rabbit test's error message ends with what the process wrote during that test,
          # and only a ring after the release says that the test ended.
          @output.clear
          @rings.clear
          @release.hand(line)
        end

        def rung?
          !@rings.tail.empty?
        end

        def tail
          @output.tail
        end

        def finish
          @output.finish
        end

        def close
          # Each close does nothing to a pipe that is closed already.
          [@release, @output, @rings].each(&:close)
          nil
        end
      end
    end
  end
end
