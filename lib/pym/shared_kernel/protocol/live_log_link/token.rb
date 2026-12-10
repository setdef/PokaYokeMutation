# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module LiveLogLink
        class Token
          def self.same?(left, right)
            # Every byte is compared, so that the time of an answer says nothing of how much of a
            # guessed token was right (a timing attack).
            differences = left.bytes.zip(right.bytes).sum { |one, other| one ^ (other || 0) }
            left.bytesize == right.bytesize && differences.zero?
          end

          def initialize(text)
            @text = text
          end

          def to_s
            @text
          end

          def path(rest = "")
            "/#{@text}/#{rest}"
          end

          def leads?(target, rest)
            Token.same?(target, path(rest))
          end
        end
      end
    end
  end
end
