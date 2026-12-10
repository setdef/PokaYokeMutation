# frozen_string_literal: true

require_relative "../scope/files"
require_relative "json_file_names"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class JsonScope
        NOT_UTF8 = "The %<reporter>s reporter can't write the file \"%<name>s\", because JSON holds only UTF-8 text " \
          "and the file's name isn't. Leave the file out of scope, or take %<reporter>s out of reporters."
        WRITES_JSON = %w[json html].freeze
        private_constant(:NOT_UTF8, :WRITES_JSON)

        def initialize(config, root, files: Scope::Files)
          @root = root
          @patterns = config.scope
          @files = files
          # The dashboard gets the report with the file names only when its type is full.
          writes = (config.dashboard_report_type == "full") ? [*WRITES_JSON, "dashboard"] : WRITES_JSON
          @reporter = config.reporters.find { |name| writes.include?(name) }
        end

        def refuse
          reporter = @reporter or return

          JsonFileNames.refuse(@files.new(@root, @patterns).to_a, NOT_UTF8, reporter)
        end
      end
    end
  end
end
