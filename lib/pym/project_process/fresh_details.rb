# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/recorded_groups"
require_relative "new_groups"

module PokaYokeMutation
  module ProjectProcess
    module FreshDetails
      def self.of(details)
        run, results, groups = details
        [run.to_s, results.to_s, NewGroups.new(SharedKernel::Generic::Processes::RecordedGroups.new(groups&.to_s))]
      end
    end
  end
end
