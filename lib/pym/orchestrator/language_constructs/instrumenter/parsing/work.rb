# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Parsing
          class Work < Data.define(:source, :plains)
            def workers(concurrency, per_worker)
              [concurrency, source.bytesize * plains.size / per_worker].min
            end

            def shares(count)
              size = plains.size
              runs = plains.each_with_index.chunk { |_plain, index| index * count / size }
              runs.map { |_share, pairs| pairs.map(&:first) }
            end

            def valid_here(syntax)
              plains.map { |plain| plain.valid?(source, syntax) }
            end

            # @dynamic source, plains
          end
        end
      end
    end
  end
end
