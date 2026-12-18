# frozen_string_literal: true

require_relative "../shared_kernel/protocol/run_messages/hit_limit"
require_relative "line_writer"

module PokaYokeMutation
  module ProjectProcess
    class RunReport < LineWriter
      def poka_yoke_started(poka_yoke)
        write(started: poka_yoke)
      end

      def poka_yoke_finished(result)
        write(finished: result)
      end

      def found(result)
        write(result:)
      end

      def past_hit_limit(hits, limit)
        write(hit_limit: SharedKernel::Protocol::RunMessages::HitLimit.new(hits:, limit:))
      end
    end
  end
end
