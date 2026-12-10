# frozen_string_literal: true

require_relative("../files")
require_relative("../templates")
require_relative("left_out_warning")

module PokaYokeMutation
  module Orchestrator
    module Scope
      module Templates
        class LeftOut
          def initialize(config, root)
            @config = config
            @root = root
          end

          def config(log)
            return @config if @config.given.include?(:scope)

            count = templates
            return @config if count.zero?

            log.warn(LeftOutWarning.new(count).to_s)
            @config.with(scope: [*patterns, LEAVE_OUT])
          end

          private def templates
            Files.new(@root, patterns).to_a.count { |path| Templates.path?(path) }
          end

          private def patterns
            @config.scope
          end
        end
      end
    end
  end
end
