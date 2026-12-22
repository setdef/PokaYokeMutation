# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/project_paths/file_name"
require_relative "write_error"

module PokaYokeMutation
  module Orchestrator
    module ProjectOutput
      class OutputFile
        class Refusals < Data.define(:writer, :file_name)
          UNWRITTEN = "%<writer>s couldn't write %<file>s: %<reason>s. Fix that, or %<remedy>s."
          BLOCKED = "%<writer>s couldn't write %<file>s, because %<blocker>s is a file, where a folder has to be. " \
            "Move that file, or %<remedy>s."
          OUTSIDE = "%<writer>s won't write %<file>s, because a symbolic link leads it to " \
            "\"%<real>s\", outside the project's root. Make the link lead inside the root, or %<remedy>s."
          MOVED = "%<writer>s won't write %<file>s, because a symbolic link on the way to it " \
            "changed while %<again>s made the folders for it. Run again, or %<remedy>s."
          private_constant(:UNWRITTEN, :BLOCKED, :OUTSIDE, :MOVED)

          def unwritten(error)
            # Ruby's message for the error adds the call that failed and the full path, which say
            # nothing to its reader.
            refusal(UNWRITTEN, reason: SystemCallError.new("", error.errno).message.delete_suffix(" - "))
          end

          def blocked(blocker)
            refusal(BLOCKED, blocker: SharedKernel::Generic::ProjectPaths::FileName.shown(blocker))
          end

          def outside(target)
            refusal(OUTSIDE, real: SharedKernel::Generic::ProjectPaths::FileName.shown(target))
          end

          def moved
            refusal(MOVED)
          end

          private def refusal(text, **details)
            names = { writer: writer.name, again: writer.again, remedy: writer.remedy, file: file_name }
            WriteError.new(format(text, **names, **details))
          end

          # @dynamic writer, file_name
        end
      end
    end
  end
end
