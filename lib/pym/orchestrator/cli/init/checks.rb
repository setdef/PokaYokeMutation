# frozen_string_literal: true

require_relative("../../configure/error")
require_relative("../../configure/origin")
require_relative("../../configure/problems")
require_relative("../../configure/reporter_names")
require_relative("../../configure/setting")
require_relative("../../configure/types")
require_relative("../choices")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Init
        class Checks
          def initialize(root, options, origin = Configure::Origin.flags)
            @root = root
            @options = options
            @origin = origin
          end

          def call
            values
            names
          end

          private def values
            settings = @options.map { |name, value| Configure::Setting.new(name, value, @origin) }
            problems = Configure::Problems.new(settings, @root).to_a
            raise(Configure::Error, problems.join("\n")) unless problems.empty?
          end

          private def names
            Choices::TEST_RUNNERS.check([String(@options["testRunner"])]) if @options.key?("testRunner")
            Choices::REPORTERS.check(Configure::ReporterNames.of(@options["reporters"])) if @options.key?("reporters")
          end
        end
      end
    end
  end
end
