# frozen_string_literal: true

require "json"
require_relative "report_file"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class JsonReport < ReportFile
        FILE_NAME = File.join("reports", "mutation", "mutation.json")
        FORMAT = -> (report) { JSON.generate(report.to_h) }
        public_constant(:FILE_NAME)
        private_constant(:FORMAT)

        def initialize(config:, root:)
          super(config:, root:, name: "json", file_name: FILE_NAME, format: FORMAT)
        end
      end
    end
  end
end
