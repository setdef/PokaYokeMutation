# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/json_value"
require_relative "suite"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Evidence < Data.define(:tools, :ruby, :options, :scope, :loaded, :green_rabbit_test, :suite)
        include SharedKernel::Protocol::JsonValue

        AFTER_THE_RESULTS = %i[
          reporters
          zone_yellow
          zone_red
          andon
          log_level
          dashboard_project
          dashboard_version
          dashboard_module
          dashboard_base_url
          dashboard_report_type
          incremental
          force
          open_report
          green_rabbit_test_only
          given
        ].freeze
        REACHED = "the poka-yokes that pym found in the green rabbit test, or what they reached,"
        CHANGES = {
          tools: "the Ruby or the Prism that pym runs with",
          ruby: "the project's Ruby",
          options: "the options that the results rest on",
          scope: "the files in scope",
          loaded: "the files that the poka-yokes loaded",
          green_rabbit_test: REACHED,
          suite: REACHED,
        }.freeze
        public_constant(:AFTER_THE_RESULTS)
        private_constant(:REACHED, :CHANGES)

        def self.readers
          { suite: Suite.method(:from_h).to_proc }
        end

        def change_since(earlier)
          name = members.find { |member| !alike?(member, earlier) }
          CHANGES[name] if name
        end

        def same_options?(other)
          options == other.options
        end

        def nearby(runs)
          runs.select { |run| beside?(run.evidence) }
        end

        def beside?(other)
          # The files in scope are among the loaded files, so the same loaded files are the same
          # code, whatever files each verification's scope held.
          !same_options?(other) && [tools, ruby, loaded] == [other.tools, other.ruby, other.loaded]
        end

        def poka_yokes_since(earlier)
          suite.changes_since(earlier.suite)
        end

        private def alike?(member, earlier)
          # A changed test file changes only its own poka-yokes, and StoredRun#recall decides which
          # stored results those leave standing, so only the poka-yokes of the other files have to
          # be as they were.
          return poka_yokes_since(earlier).alike_elsewhere? if member == :suite

          public_send(member) == earlier.public_send(member)
        end

        # @dynamic tools, ruby, options, scope, loaded, green_rabbit_test, suite
      end
    end
  end
end
