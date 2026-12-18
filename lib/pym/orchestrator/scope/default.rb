# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Scope
      module Default
        RUBY = %w[lib/**/*.rb app/**/*.rb].freeze
        TEMPLATES = %w[lib/**/*.erb app/**/*.erb].freeze
        LEFT_OUT = %w[!**/test/**/* !**/spec/**/* !**/*_test.rb !**/*_spec.rb].freeze
        PATTERNS = [*RUBY, *TEMPLATES, *LEFT_OUT].freeze
        WITHOUT_TEMPLATES = [*RUBY, *LEFT_OUT].freeze
        public_constant(:PATTERNS, :WITHOUT_TEMPLATES)
        private_constant(:RUBY, :TEMPLATES, :LEFT_OUT)
      end
    end
  end
end
