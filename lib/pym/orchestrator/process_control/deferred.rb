# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module ProcessControl
      module Deferred
        def self.signals(&)
          Thread.handle_interrupt(Object => :never, &)
        end

        def self.lifted(&)
          Thread.handle_interrupt(Object => :immediate, &)
        end
      end
    end
  end
end
