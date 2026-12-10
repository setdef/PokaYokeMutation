# frozen_string_literal: true

require "delegate"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        class ErbHandler < SimpleDelegator
          WAY = "ActionView's handler for .erb"
          private_constant(:WAY)

          def call(template, source)
            served = Templates.text(source, template.identifier, WAY)
            # The handler copies the text before its engine sees it, and the
            # template's path has already chosen what the engine gets.
            Templates.named { __getobj__.call(template, served || source) }
          end
        end
      end
    end
  end
end
