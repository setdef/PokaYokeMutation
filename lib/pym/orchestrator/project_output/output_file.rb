# frozen_string_literal: true

require "English"
require "fileutils"
require_relative "output_file/refusals"
require_relative "output_file/whole_file"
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

        def initialize(writer, root, file_name)
          @refusals = Refusals.new(writer:, file_name:)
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
          raise(@refusals.moved) unless landing == target

          target
        end

        private def landing
          target = @boundary.target(@path)
          return target if @boundary.inside?(target)

          raise(@refusals.outside(target))
        end

        private def refusing_the_system
          yield
        rescue SystemCallError
          raise(refused_by_the_system(_ = $ERROR_INFO))
        end

        private def refused_by_the_system(error)
          blocker = @boundary.blocker(@file_name)
          blocker ? @refusals.blocked(blocker) : @refusals.unwritten(error)
        end

        # @dynamic path
      end
    end
  end
end
