# frozen_string_literal: true

require_relative "recording"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class Counting < Recording
        def hit(*ids)
          deliver(ids, Ractor.current) do
            HIT_COUNTS.count(ids)
            RECORDER.record(ids)
          end
        end
      end
    end
  end
end
