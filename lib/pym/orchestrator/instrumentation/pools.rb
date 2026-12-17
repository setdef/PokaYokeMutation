# frozen_string_literal: true

require_relative "../language_constructs/instrumenter/parsing/pool"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class Pools
        attr_reader :ruby

        def initialize(concurrency, syntax)
          # A pool starts no worker until a file has enough to parse.
          @ruby = LanguageConstructs::Instrumenter::Parsing::Pool.new(concurrency, syntax)
        end

        def open
          yield(self)
        ensure
          @ruby.stop
        end

        # @dynamic ruby
      end
    end
  end
end
