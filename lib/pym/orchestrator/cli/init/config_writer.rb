# frozen_string_literal: true

require_relative("../../configure/error")
require_relative("../../configure/origin")
require_relative("../../configure/sources")
require_relative("../../project_output/output_file")
require_relative("config_text")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Init
        class ConfigWriter
          NAME = Configure::Sources::KDL_FILE
          public_constant(:NAME)
          WRITER = ProjectOutput::OutputFile::Writer.new(
            name: "The init command",
            again: "the command",
            remedy: "write the file yourself"
          )
          private_constant(:WRITER)

          def initialize(root)
            @root = root
            @file = ProjectOutput::OutputFile.new(WRITER, root, NAME)
          end

          def refuse_existing
            return unless File.exist?(File.join(@root, NAME))

            raise(Configure::Error, "#{NAME} already exists, so nothing was written. Delete it first.")
          end

          def write(answers)
            # Someone may have written a file while the questions were asked.
            refuse_existing
            @file.replace(ConfigText.new(answers.options, Configure::Origin.kdl(NAME)).to_s)
            NAME
          end
        end
      end
    end
  end
end
