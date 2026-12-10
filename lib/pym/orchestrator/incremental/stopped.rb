# frozen_string_literal: true

require "English"
require_relative "../cleanup/limit"
require_relative "../project_output/output_file/write_error"
require_relative "../wording/quantity"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Stopped
        KEPT = "Stored in %<file>s the results of %<count>s that pym ran through your poka-yokes before a signal " \
          "stopped pym, for pym to reuse in the next verification."
        LATE = "Didn't store results in %<file>s: a signal stopped pym, and its %<seconds>s seconds to clean up " \
          "ran out before it wrote the file."
        private_constant(:KEPT, :LATE)

        def initialize(store, log, limit)
          @store = store
          @log = log
          @limit = limit
        end

        def keep(evidence, results, kept)
          return if results.empty?

          @log.puts(stored(evidence, results, kept) || format(LATE, file: Store::FILE_NAME, seconds: Cleanup::Limit::SECONDS))
        rescue ProjectOutput::OutputFile::WriteError
          # The signal still ends the verification, whatever the write did.
          @log.puts($ERROR_INFO.to_s)
        end

        private def stored(evidence, results, kept)
          @limit.within do
            @store.write(evidence, results, kept)
            format(KEPT, count: Wording::Quantity.new(results.size, "red rabbit"), file: Store::FILE_NAME)
          end
        end
      end
    end
  end
end
