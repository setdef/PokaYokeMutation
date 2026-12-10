# frozen_string_literal: true

require_relative "html_page"
require_relative "report_file"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class HtmlReport < ReportFile
        FILE_NAME = File.join("reports", "mutation", "mutation.html")
        public_constant(:FILE_NAME)

        def initialize(config:, root:)
          super(config:, root:, name: "html", file_name: FILE_NAME, format: HtmlPage.new)
        end
      end
    end
  end
end
