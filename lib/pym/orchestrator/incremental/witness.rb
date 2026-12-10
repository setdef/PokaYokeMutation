# frozen_string_literal: true

require_relative "evidence"
require_relative "findings"
require_relative "fingerprint"
require_relative "loaded_files"
require_relative "suite"
require_relative "test_files"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Witness
        def initialize(config, project, observed, parser:)
          @config = config
          @project = project
          @observed = observed
          @parser = parser
        end

        def evidence
          Evidence.new(tools:, ruby:, options:, scope:, loaded:, green_rabbit_test:, suite:)
        end

        private def tools
          Fingerprint.of([@parser, RUBY_DESCRIPTION])
        end

        private def ruby
          Fingerprint.of(@project.ruby.to_h.values)
        end

        private def options
          bearing = @config.to_h.except(*Evidence::AFTER_THE_RESULTS)
          Fingerprint.of(bearing.map { |name, value| "#{name}=#{value.inspect}" })
        end

        private def scope
          sorted = @observed.texts.sort_by { |name, _text| name.b }
          Fingerprint.of(sorted.flatten)
        end

        private def green_rabbit_test
          Findings.new(@observed.green_rabbit_test).fingerprint
        end

        private def loaded
          LoadedFiles.new(@observed.green_rabbit_test, test_files).fingerprint
        end

        private def suite
          Suite.of(test_files, @observed.green_rabbit_test)
        end

        private def test_files
          @test_files ||= TestFiles.of(@project.root, @config.test_runner, @observed.green_rabbit_test)
        end
      end
    end
  end
end
