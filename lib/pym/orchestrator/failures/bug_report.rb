# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Failures
      class BugReport
        FORUM = "https://forum.setdef.com/c/pym/16"
        public_constant(:FORUM)

        def initialize(error)
          @error = error
        end

        def summary
          "pym stopped because of a bug: #{@error.class}"
        end

        def to_s
          <<~TEXT.chomp
            #{summary}: #{@error.message}
            #{Array(@error.backtrace).join("\n")}
            Report it on the forum at #{FORUM}
            Include the command you ran, what it printed, your Ruby version,
            your operating system, and the backtrace above.
          TEXT
        end
      end
    end
  end
end
