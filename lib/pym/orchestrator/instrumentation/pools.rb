# frozen_string_literal: true

require_relative "../language_constructs/instrumenter/parsing/pool"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class Pools
        attr_reader :ruby, :template

        def initialize(concurrency, syntax)
          # A pool starts no worker until a file has enough to parse.
          @ruby = LanguageConstructs::Instrumenter::Parsing::Pool.new(concurrency, syntax)
          # An engine's code runs inside a method, and a layout's yield is a
          # syntax error in a whole script.
          @template = LanguageConstructs::Instrumenter::Parsing::Pool.new(concurrency, syntax.with(script: :partial))
        end

        def open
          yield(self)
        ensure
          begin
            @ruby.stop
          ensure
            @template.stop
          end
        end

        # @dynamic ruby, template
      end
    end
  end
end
