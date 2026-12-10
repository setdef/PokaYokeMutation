# frozen_string_literal: true

require_relative "../../../shared_kernel/protocol/packing"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Forks
        class Lines
          KINDS = { poka_yoke: :poka_yoke_hit, static: :static_hit, load: :file_load }.transform_keys(&:to_s).freeze
          private_constant(:KINDS)

          def initialize(buckets)
            @buckets = buckets
          end

          def apply(lines)
            lines.each { |line| take(*line.split) }
            nil
          end

          private def take(kind, *words)
            __send__(KINDS[kind], words)
          end

          private def poka_yoke_hit(words)
            # The child's stack found the hit outside any file's load, and the
            # stack of the process that reads it holds no such load either.
            @buckets.record(ids(words))
            nil
          end

          private def static_hit(words)
            @buckets.add_static(ids(words))
          end

          private def file_load(words)
            bytes, encoding = words
            @buckets.load_began(SharedKernel::Protocol::Packing.unpack(bytes.to_s).force_encoding(encoding.to_s))
          end

          private def ids(words)
            words.map { |word| Integer(word, 10) }
          end
        end
      end
    end
  end
end
