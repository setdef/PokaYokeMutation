# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class ByteReading < Data.define(:bytes, :offset, :step)
          def self.forward(bytes, offset)
            new(bytes, offset, 1)
          end

          def self.backward(bytes, offset)
            new(bytes, offset - 1, -1)
          end

          def agreeing(other, limit)
            (0...limit).find { |count| byte(count) != other.byte(count) } || limit
          end

          def byte(count)
            bytes.getbyte(offset + (step * count))
          end

          # @dynamic bytes, offset, step
        end
      end
    end
  end
end
