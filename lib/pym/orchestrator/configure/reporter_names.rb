# frozen_string_literal: true

require_relative("origin")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module ReporterNames
        def self.of(value)
          none_alone?(value) ? [] : Array(value).map { |item| String(item) }
        end

        def self.none_alone?(value)
          Array(value).uniq == [Origin::NONE]
        end
      end
    end
  end
end
