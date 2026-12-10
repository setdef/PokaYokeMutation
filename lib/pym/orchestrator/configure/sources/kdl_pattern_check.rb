# frozen_string_literal: true

require_relative("kdl_argument")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        class KdlPatternCheck
          WITHOUT_QUOTES = 'Write each pattern in quotes, as "lib/**/*.rb": outside quotes, KDL reads /* as the ' \
            "start of a comment."
          private_constant(:WITHOUT_QUOTES)

          def initialize(node, keys, names)
            @node = node
            @keys = keys
            @names = names
          end

          def to_a
            return [] unless @names.patterns?(@keys)

            words = bare_words
            words.empty? ? [] : [message(words)]
          end

          private def message(words)
            written = (words.size == 1) ? "a pattern" : "patterns"
            "#{@names.mention(@keys)} has #{written} without quotes: #{words.join(', ')}. #{WITHOUT_QUOTES}"
          end

          private def bare_words
            entries = @node.entries.reject(&:name)
            arguments = entries.map { |entry| KdlArgument.new(entry) }
            bare = arguments.reject(&:quoted?)
            bare.map(&:plain)
          end
        end
      end
    end
  end
end
