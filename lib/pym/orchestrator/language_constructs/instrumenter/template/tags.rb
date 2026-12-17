# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Template
          class Tags < Data.define(:code, :comments, :fault)
            Fault = Data.define(:reason, :line)
            public_constant(:Fault)

            def self.unread(reason, line)
              new(code: [], comments: [], fault: Fault.new(reason:, line:))
            end

            def initialize(code:, comments:, fault: nil)
              super
            end

            # @dynamic code, comments, fault
          end
        end
      end
    end
  end
end
