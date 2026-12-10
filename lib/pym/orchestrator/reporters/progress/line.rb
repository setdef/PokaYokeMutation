# frozen_string_literal: true

require_relative "../ink"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class Progress
        class Line
          BAR_WIDTH = 50
          NO_INK = Ink.new(enabled: false)
          private_constant(:BAR_WIDTH, :NO_INK)

          def initialize(tally, elapsed:, ink:)
            @tally = tally
            @elapsed = elapsed
            @ink = ink
          end

          def bar(columns)
            room = columns - Line.new(@tally, elapsed: @elapsed, ink: NO_INK).frame("").length
            frame(filled(room.clamp(0, BAR_WIDTH)))
          end

          def frame(bar)
            "Verifying  [#{bar}] #{@tally.percent}% (#{@tally.times(@elapsed)}) #{count} (#{counts})"
          end

          def plain
            "Verifying #{@tally.percent}% (#{@tally.times(@elapsed)}) #{count} (#{counts})"
          end

          private def filled(width)
            done = (width * @tally.fraction).round
            "#{@ink.paint(:green, '=' * done)}#{' ' * (width - done)}"
          end

          private def count
            "#{@tally.completed}/#{@tally.red_rabbits} red rabbits run through your poka-yokes"
          end

          private def counts
            falsely_accepted = flag(:red, @tally.falsely_accepted, "falsely accepted")
            "#{falsely_accepted}, #{flag(:yellow, @tally.timed_out, 'with Timeout')}"
          end

          private def flag(color, count, label)
            text = "#{count} #{label}"
            count.positive? ? @ink.paint(color, text) : text
          end
        end
      end
    end
  end
end
