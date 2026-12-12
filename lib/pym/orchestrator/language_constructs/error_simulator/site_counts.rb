# frozen_string_literal: true

require_relative "sites"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class SiteCounts
          def initialize
            @counts = Hash.new(0).compare_by_identity
          end

          def add(site)
            @counts[site] += 1
          end

          def on(node)
            @counts[node]
          end

          def held?(node)
            # What lies inside a node comes from the tree, and not the bytes,
            # because a heredoc's body lies after the last byte of the call that
            # holds it.
            on(node).positive? || Sites.children(node).any? { |child| held?(child) }
          end
        end
      end
    end
  end
end
