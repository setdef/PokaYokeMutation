# frozen_string_literal: true

require_relative "read"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        class Match < Data.define(:file, :read)
          def self.of(file, original, bytes)
            read = Read.of(original, bytes)
            new(file:, read:) if read
          end

          def self.nearest(matches)
            first = matches.map(&:rank).min
            matches.select { |match| match.rank == first }
          end

          def rank
            read.rank
          end

          def text(given, cache)
            read.call(cache.text(file).b).force_encoding(given.encoding)
          end

          # @dynamic file, read
        end
      end
    end
  end
end
