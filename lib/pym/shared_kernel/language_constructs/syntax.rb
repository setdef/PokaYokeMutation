# frozen_string_literal: true

require "prism"
require_relative "unknown_syntax_error"

module PokaYokeMutation
  module SharedKernel
    module LanguageConstructs
      class Syntax < Data.define(:ruby_version, :script)
        PARSER = "Prism #{Prism::VERSION}".freeze
        public_constant(:PARSER)

        def self.read(words)
          ruby_version, script = Array(words)
          new(ruby_version: String(ruby_version), script: (script || "whole").to_sym)
        end

        def initialize(ruby_version:, script: :whole)
          super
        end

        def parse(source)
          Prism.parse(source, version:, partial_script: script == :partial)
        end

        def lex(source)
          Prism.lex(source, version:)
        end

        def words
          [ruby_version, script.to_s]
        end

        private def version
          # Prism's syntax depends on the minor version only, and it accepts
          # any patch level, so the minor version with a patch level of 0
          # stands for every Ruby of that minor.
          version = "#{ruby_version.split('.').first(2).join('.')}.0"
          Prism.parse("", version:)
          version
        rescue ArgumentError
          raise(UnknownSyntaxError.of(Prism::VERSION, ruby_version))
        end

        # @dynamic ruby_version, script
      end
    end
  end
end
