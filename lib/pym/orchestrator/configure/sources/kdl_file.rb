# frozen_string_literal: true

require "English"
require "ferro/kdl"
require_relative("../error")
require_relative("../origin")
require_relative("kdl_entries")
require_relative("kdl_fault")
require_relative("utf8_text")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        class KdlFile
          attr_reader :path, :label

          def initialize(path, label: path)
            @path = path
            @label = label
          end

          def read
            return unless File.file?(path)

            KdlEntries.new(origin).of(document(text).nodes)
          end

          def origin
            Origin.kdl(label)
          end

          private def text
            content = File.read(path, encoding: Encoding::UTF_8)
            problem = Utf8Text.new(content).problem
            raise(invalid("isn't valid KDL: #{problem}")) if problem

            content
          rescue SystemCallError
            raise(Error, "Can't read #{label}: #{$ERROR_INFO}")
          end

          private def document(text)
            Ferro::Kdl::KdlDocument.parse(text)
          rescue Ferro::Kdl::KdlError
            raise(invalid(KdlFault.of(_ = $ERROR_INFO)))
          end

          private def invalid(problem)
            Error.new("#{label} #{problem}")
          end

          # @dynamic path, label
        end
      end
    end
  end
end
