# frozen_string_literal: true

require_relative("../generic/plain_failure")

module PokaYokeMutation
  module SharedKernel
    module LanguageConstructs
      class UnknownSyntaxError < SharedKernel::Generic::PlainFailure
        def self.of(prism_version, ruby_version)
          new(
            "pym parses your files with Prism #{prism_version}, " \
              "which can't parse the syntax of Ruby #{ruby_version}. " \
              "Run your poka-yokes on Ruby 3.3 to 4.1, " \
              "or install a release of pym whose Prism parses the syntax of Ruby #{ruby_version}."
          )
        end
      end
    end
  end
end
