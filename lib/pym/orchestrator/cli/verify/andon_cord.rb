# frozen_string_literal: true

require_relative("../../wording/two_decimals")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class AndonCord
          PULLED = "Andon cord pulled: the miss rate, %<rate>s%%, is over %<andon>s%% (andon)."
          private_constant(:PULLED)

          def initialize(andon)
            @andon = andon
          end

          def pull(miss_rate, stream)
            andon = @andon
            return 0 unless miss_rate && andon && miss_rate.over?(andon)

            stream.puts(format(PULLED, rate: Wording::TwoDecimals.of(miss_rate.percent), andon: format("%g", andon)))
            1
          end
        end
      end
    end
  end
end
