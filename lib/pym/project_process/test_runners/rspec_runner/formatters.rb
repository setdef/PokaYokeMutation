# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class RSpecRunner
        class Formatters
          def self.taken_from(settings)
            # RSpec opens a formatter's --out file when it configures the
            # formatter, which would empty a file of the project's.
            new((settings.delete(:formatters) || []).map(&:first))
          end

          def initialize(names)
            @names = names
          end

          def load
            loader = ::RSpec.configuration.formatter_loader
            # find_formatter is how RSpec finds a formatter's class, requiring
            # its file when the class isn't defined, before it makes the
            # formatter, and RSpec has no public way to find one.
            names.each { |name| loader.__send__(:find_formatter, name) }
          end

          private def names
            @names.empty? ? [::RSpec.configuration.default_formatter] : @names
          end
        end
      end
    end
  end
end
