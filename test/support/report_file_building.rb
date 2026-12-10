# frozen_string_literal: true

require_relative("report_building")
require "pym/orchestrator/reporters/report_file"

module PokaYokeMutation
  # Builds the ReportFile of the sample project, for the tests of what it
  # writes and refuses to write.
  module ::ReportFileBuilding
    include ReportBuilding

    # A reporter named plain that writes +file_name+ under +root+. Its +format+
    # says which file of the report it holds, unless given another.
    def reporter(root, file_name: "plain.txt", format: -> (report) { "#{report.to_h[:files].keys.first} reported" })
      Orchestrator::Reporters::ReportFile.new(config: Sample.config, root:, name: "plain", file_name:, format:)
    end
  end
end
