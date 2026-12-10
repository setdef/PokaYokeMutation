# frozen_string_literal: true

require_relative("path_part")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class ReportPath
          def initialize(project, version)
            @project = project
            @version = version
          end

          def to_s
            # Stryker's dashboard documentation puts /api/reports/ after the base URL, and leaves
            # the slashes of a project and of a version unescaped.
            "/api/reports/#{PathPart.new(@project)}/#{PathPart.new(@version)}"
          end
        end
      end
    end
  end
end
