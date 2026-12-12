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
        end
      end
    end
  end
end
