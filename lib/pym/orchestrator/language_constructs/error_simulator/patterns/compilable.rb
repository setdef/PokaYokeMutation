# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Patterns
          module Compilable
            def self.pattern?(pattern, options)
              # Regexp.new warns on standard error about a pattern that is valid but
              # unusual, and simulating errors in patterns makes many of those.
              # @type var verbose: bool?
              verbose = $VERBOSE
              $VERBOSE = nil
              Regexp.new(pattern, options)
              true
            rescue RegexpError
              false
            ensure
              $VERBOSE = verbose
            end
          end
        end
      end
    end
  end
end
