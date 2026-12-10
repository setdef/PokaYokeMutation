# frozen_string_literal: true

require_relative "sites"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Occupancy
          def initialize(candidates)
            @counts = Hash.new(0).compare_by_identity
            candidates.each { |candidate| @counts[candidate.site] += 1 if candidate.live? }
          end

          def alone?(candidate)
            # What lies inside a site comes from the tree, and not the bytes,
            # because a heredoc's body lies after the last byte of the call that
            # holds it.
            site = candidate.site
            @counts[site] == (candidate.live? ? 1 : 0) && Sites.children(site).none? { |child| held?(child) }
          end

          private def held?(node)
            @counts[node].positive? || Sites.children(node).any? { |child| held?(child) }
          end
        end
      end
    end
  end
end
