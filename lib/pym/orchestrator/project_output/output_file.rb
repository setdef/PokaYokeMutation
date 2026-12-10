# frozen_string_literal: true

require "English"
require "fileutils"
require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "output_file/whole_file"
require_relative "output_file/write_error"
require_relative "write"

module PokaYokeMutation
  module Orchestrator
    module ProjectOutput
      class OutputFile
        class Writer < Data.define(:name, :again, :remedy)
          def self.reporter(name)
            new(name: "The #{name} reporter", again: "the reporter", remedy: "take #{name} out of reporters")
          end

          # @dynamic name, again, remedy
        end

        NOT_WRITTEN = "%<writer>s couldn't write %<file>s: %<error>s. Fix the error, or %<remedy>s."
        OUTSIDE = "%<writer>s won't write %<file>s, because a symbolic link leads it to " \
          "\"%<real>s\", outside the project's root. Make the link lead inside the root, or %<remedy>s."
        MOVED = "%<writer>s won't write %<file>s, because a symbolic link on the way to it " \
          "changed while %<again>s made the folders for it. Run again, or %<remedy>s."
        private_constant(:NOT_WRITTEN, :OUTSIDE, :MOVED)

        def initialize(writer, root, file_name)
          @writer = writer
          @file_name = file_name
          @path = File.join(root, file_name)
          @boundary = Write.new(root)
        end

        attr_reader :path

        def keep_inside
          refusing_the_system { landing }
        end

        def write(content)
          refusing_the_system { File.write(made, content) }
        end

        def replace(content)
          refusing_the_system { WholeFile.write(made, content) }
        end

        def check
          refusing_the_system { WholeFile.check(made) }
        end

        private def made
          target = landing
          FileUtils.mkdir_p(File.dirname(target))
          raise(WriteError, message(MOVED)) unless landing == target

          target
        end

        private def landing
          target = @boundary.target(@path)
          return target if @boundary.inside?(target)

          raise(WriteError, message(OUTSIDE, real: SharedKernel::Generic::ProjectPaths::FileName.shown(target)))
        end

        private def refusing_the_system
          yield
        rescue SystemCallError
          raise(WriteError, message(NOT_WRITTEN, error: $ERROR_INFO))
        end

        private def message(text, **details)
          writer = @writer
          format(text, writer: writer.name, again: writer.again, remedy: writer.remedy, file: @file_name, **details)
        end

        # @dynamic path
      end
    end
  end
end
