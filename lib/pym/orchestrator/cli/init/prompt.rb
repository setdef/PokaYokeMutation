# frozen_string_literal: true

require_relative("../../../shared_kernel/generic/project_paths/file_name")
require_relative("input_ended")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Init
        class Prompt
          ENDED = "The input ended before every question had an answer, so nothing was written."
          private_constant(:ENDED)

          def initialize(input, stderr)
            @input = input
            @stderr = stderr
          end

          def interactive?
            @input.tty?
          end

          def ask(question)
            @stderr.write("#{question} ")
            line = @input.gets
            raise(InputEnded, ENDED) unless line

            # A terminal in another encoding gives bytes that aren't UTF-8, and String#strip raises
            # on them. Kept as bytes, such an answer is refused by the checks, as a flag's value is.
            SharedKernel::Generic::ProjectPaths::FileName.of(line).strip
          end

          def say(line)
            @stderr.puts(line)
          end
        end
      end
    end
  end
end
