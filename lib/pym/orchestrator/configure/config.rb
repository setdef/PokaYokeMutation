# frozen_string_literal: true

require "etc"
require_relative "../../shared_kernel/protocol/test_runner_recipe"
require_relative "../log"

module PokaYokeMutation
  module Orchestrator
    class Configure
      class Config < Data.define(
        :scope,
        :test_runner,
        :reporters,
        :concurrency,
        :max_test_runner_reuse,
        :zone_yellow,
        :zone_red,
        :andon,
        :timeout_ms,
        :timeout_factor,
        :green_rabbit_test_timeout_minutes,
        :green_rabbit_test_only,
        :ignore_static,
        :permit,
        :allow_empty,
        :incremental,
        :force,
        :open_report,
        :minitest_test_files,
        :rspec_test_files,
        :log_level,
        :dashboard_project,
        :dashboard_version,
        :dashboard_module,
        :dashboard_base_url,
        :dashboard_report_type,
        :given
      )
        OPTIONS = {
          scope: :scope,
          testRunner: :test_runner,
          reporters: :reporters,
          concurrency: :concurrency,
          maxTestRunnerReuse: :max_test_runner_reuse,
          "zone.yellow": :zone_yellow,
          "zone.red": :zone_red,
          andon: :andon,
          timeoutMS: :timeout_ms,
          timeoutFactor: :timeout_factor,
          greenRabbitTestTimeoutMinutes: :green_rabbit_test_timeout_minutes,
          greenRabbitTestOnly: :green_rabbit_test_only,
          ignoreStatic: :ignore_static,
          permit: :permit,
          allowEmpty: :allow_empty,
          incremental: :incremental,
          force: :force,
          openReport: :open_report,
          "minitest.testFiles": :minitest_test_files,
          "rspec.testFiles": :rspec_test_files,
          logLevel: :log_level,
          "dashboard.project": :dashboard_project,
          "dashboard.version": :dashboard_version,
          "dashboard.module": :dashboard_module,
          "dashboard.baseUrl": :dashboard_base_url,
          "dashboard.reportType": :dashboard_report_type,
        }.transform_keys(&:to_s).freeze
        NO_PERMITS = Array(nil).freeze
        NONE_GIVEN = Array(nil).freeze
        DEFAULTS = {
          reporters: %w[clear-text progress html].freeze,
          max_test_runner_reuse: 1,
          zone_yellow: 20,
          zone_red: 40,
          andon: nil,
          timeout_ms: 5000,
          timeout_factor: 1.5,
          green_rabbit_test_timeout_minutes: 5,
          green_rabbit_test_only: false,
          ignore_static: false,
          # NO_PERMITS and NONE_GIVEN are Array(nil), not [], because Steep
          # refuses an empty array without a type, and RuboCop refuses the
          # trailing comment that would give it one.
          permit: NO_PERMITS,
          allow_empty: false,
          incremental: false,
          force: false,
          open_report: false,
          minitest_test_files: nil,
          rspec_test_files: nil,
          log_level: Log::DEFAULT,
          dashboard_project: nil,
          dashboard_version: nil,
          dashboard_module: nil,
          # The default of every Stryker, as stryker-mutator.github.io gives it in
          # docs/General/dashboard.md.
          dashboard_base_url: "https://dashboard.stryker-mutator.io",
          dashboard_report_type: "full",
        }.freeze
        RUNNER_KEYWORDS = Hash.new(Hash(nil).freeze).merge!(
          { minitest: { files: :minitest_test_files }.freeze, rspec: { files: :rspec_test_files }.freeze }
            .transform_keys(&:to_s)
        ).freeze
        public_constant(:OPTIONS, :DEFAULTS, :NO_PERMITS, :NONE_GIVEN, :RUNNER_KEYWORDS)

        def self.default_concurrency(processors = Etc.nprocessors)
          return processors if processors <= 4

          processors - 1
        end

        def initialize(**options)
          defaults = DEFAULTS.merge(concurrency: self.class.default_concurrency, given: NONE_GIVEN)
          super(**defaults.merge(options))
        end

        def test_runner_recipe
          values = RUNNER_KEYWORDS[test_runner].transform_values { |field| public_send(field) }
          SharedKernel::Protocol::TestRunnerRecipe.new(test_runner, values.compact)
        end

        # @dynamic scope, test_runner, reporters, concurrency, max_test_runner_reuse, zone_yellow, zone_red, andon
        # @dynamic timeout_ms, timeout_factor, green_rabbit_test_timeout_minutes, green_rabbit_test_only, ignore_static
        # @dynamic permit
        # @dynamic allow_empty, incremental, force, open_report, minitest_test_files, rspec_test_files, log_level
        # @dynamic dashboard_project
        # @dynamic dashboard_version
        # @dynamic dashboard_module
        # @dynamic dashboard_base_url, dashboard_report_type, given
      end
    end
  end
end
