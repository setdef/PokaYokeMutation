# frozen_string_literal: true

require "timeout"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module LiveLog
        class Reaper
          attr_reader :pid

          def initialize(pid)
            @pid = pid
          end

          def within(deadline)
            left = deadline.left
            return kill unless left.positive?

            Timeout.timeout(left) { reap }
          rescue Timeout::Error
            kill
          end

          def kill
            Process.kill(:KILL, @pid)
            reap
          rescue SystemCallError
            # The process has ended and been reaped, or Windows refuses to
            # end one that has ended already.
            reap
          end

          private def reap
            Process.wait(@pid)
            nil
          rescue Errno::ECHILD
            nil
          end

          # @dynamic pid
        end
      end
    end
  end
end
