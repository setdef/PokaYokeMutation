# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Scope
      module Templates
        class LeftOutWarning
          def initialize(count)
            @count = count
          end

          def to_s
            "Warning: pym leaves out #{@count} ERB #{(@count == 1) ? 'template' : 'templates'}, which the " \
              "default scope patterns match, because it doesn't make red rabbits from ERB templates. " \
              'Name the files you want in scope, as in --scope "lib/**/*.rb", to choose your own.'
          end
        end
      end
    end
  end
end
