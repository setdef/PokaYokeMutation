# frozen_string_literal: true

require_relative "json_file_names"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class JsonNames
        NOT_UTF8 = "The %<reporter>s reporter can't write the poka-yoke file \"%<name>s\", because JSON holds only " \
          "UTF-8 text and the file's name isn't. Rename the file, or take %<reporter>s out of reporters."
        private_constant(:NOT_UTF8)

        def initialize(reporter)
          @reporter = reporter
        end

        def refuse_in(results)
          JsonFileNames.refuse(results.filter_map { |result| result.poka_yoke.file }, NOT_UTF8, @reporter)
        end
      end
    end
  end
end
