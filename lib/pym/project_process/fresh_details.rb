# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/recorded_groups"
require_relative "new_groups"
require_relative "reuse_limit"

module PokaYokeMutation
  module ProjectProcess
    module FreshDetails
      def self.of(details)
        run, results, groups, reuse = details
        recorded = SharedKernel::Generic::Processes::RecordedGroups.new(groups&.to_s)
        # A process that isn't told, as a static red rabbit's isn't, records as it would beside
        # workers that each run one red rabbit test, which counts no hits.
        limit = reuse ? ReuseLimit.parse(reuse.to_s) : ReuseLimit.new(limit: 1)
        [run.to_s, results.to_s, NewGroups.new(recorded), limit]
      end
    end
  end
end
