# frozen_string_literal: true

require_relative("../generic/plain_failure")

module PokaYokeMutation
  module SharedKernel
    module LanguageConstructs
      class UnknownSyntaxError < SharedKernel::Generic::PlainFailure
        def self.of(ruby_version)
          new(
            "pym can't read the syntax of Ruby #{ruby_version}, the Ruby that runs your poka-yokes. " \
              "Run your poka-yokes on Ruby 4.0 or 4.1, or install a release of pym that reads Ruby #{ruby_version}."
          )
        end
      end
    end
  end
end
