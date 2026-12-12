# frozen_string_literal: true

require_relative "argument_list"
require_relative "site_counts"
require_relative "sites"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Occupancy
          def initialize(candidates, policy)
            @live = SiteCounts.new
            @uncompanioned = SiteCounts.new
            candidates.select(&:live?).each do |candidate|
              site = candidate.site
              @live.add(site)
              @uncompanioned.add(site) unless policy.companion?(candidate)
            end
          end

          def alone?(candidate)
            site = candidate.site
            @live.on(site) == (candidate.live? ? 1 : 0) &&
              Sites.children(site).none? { |child| counts_below(site, child).held?(child) }
          end

          private def counts_below(site, child)
            ArgumentList.of?(site, child) ? @uncompanioned : @live
          end
        end
      end
    end
  end
end
