# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/recorded_groups"
require_relative "new_groups"
require_relative "release_wait"

module PokaYokeMutation
  module ProjectProcess
    class FreshStart
      def initialize(groups = NewGroups.new(SharedKernel::Generic::Processes::RecordedGroups.new(nil)), input = $stdin)
        @groups = groups
        @input = input
      end

      def call
        ReleaseWait.started(@input)
        @groups.install
      end
    end
  end
end
