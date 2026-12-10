# frozen_string_literal: true

require "prism"
require_relative "../../../../shared_kernel/generic/project_paths/file_name"
require_relative "code_lines"
require_relative "comment"
require_relative "comment_text"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Permits
          class Directives
            UNKNOWN = "%<where>s: warning: %<name>s isn't the name of a language construct, so pym leaves it out of " \
              "this comment. The valid names are %<valid>s."
            private_constant(:UNKNOWN)

            def self.none(log:)
              new(file: "", result: Prism.parse(""), names: [], log:)
            end

            def initialize(file:, result:, names:, log:, comments: CommentText.in(result))
              code = CodeLines.new(result)
              @names = names
              @log = log
              @comments = comments.filter_map { |comment| Comment.read(comment, code) }
              @comments.each { |comment| report(comment, "#{SharedKernel::Generic::ProjectPaths::FileName.shown(file)}:#{comment.line}") }
            end

            def reason(candidate)
              # @type var none: String?
              none = nil
              @comments.reduce(none) do |earlier, comment|
                comment.decide(candidate, earlier)
              end
            end

            private def report(comment, where)
              comment.unknown(@names.map(&:downcase)).each do |name|
                @log.warn(format(UNKNOWN, where:, name: name.inspect, valid: @names.join(", ")))
              end
            end
          end
        end
      end
    end
  end
end
